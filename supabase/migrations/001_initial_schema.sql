-- Social Archive — 단일 마이그레이션(이 파일만 실행).
-- 트리거는 DROP IF EXISTS 후 CREATE 하므로 SQL을 여러 번 실행해도 트리거 이름 충돌은 나지 않습니다.
-- (테이블·정책은 이미 있으면 별도 오류가 납니다. 완전 초기화는 DB 리셋 후 이 스크립트 1회 실행을 권장합니다.)
-- 포함: profiles, video_topics, videos(source_url·좋아요/싫어요), video_genres(태그별 멤버십 잠금), video_reactions,
--       찜·마크·메모·댓글, 전체 RLS.
-- 영상 소스: Storage 경로 또는 public 경로 중 하나 필수 (Cloudinary 없음).

create extension if not exists "pgcrypto";

-- ----------------------------------------------------------------------------
-- Profiles
-- ----------------------------------------------------------------------------
create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  role text not null default 'user' check (role in ('user', 'admin')),
  membership_active_until timestamptz,
  membership_tag_grants text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at := now();
  return new;
end;
$$;

drop trigger if exists profiles_updated_at on public.profiles;
create trigger profiles_updated_at
  before update on public.profiles
  for each row execute function public.set_updated_at();

create or replace function public.handle_new_user()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  insert into public.profiles (user_id, display_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email, '@', 1))
  );
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- RLS에서 쓰는 헬퍼 (카탈로그 테이블보다 먼저 정의)
create or replace function public.is_admin(uid uuid)
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.user_id = uid and p.role = 'admin'
  );
$$;

create or replace function public.has_active_membership(uid uuid)
returns boolean language sql stable security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles p
    where p.user_id = uid
      and p.membership_active_until is not null
      and p.membership_active_until > now()
  );
$$;

-- ----------------------------------------------------------------------------
-- 종목 카탈로그
-- ----------------------------------------------------------------------------
create table public.video_topics (
  name text primary key,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

insert into public.video_topics (name, sort_order) values ('bachata', 0);

alter table public.video_topics enable row level security;

create policy video_topics_select on public.video_topics
  for select using (true);

create policy video_topics_insert_admin on public.video_topics
  for insert with check (public.is_admin(auth.uid()));

create policy video_topics_delete_admin on public.video_topics
  for delete using (public.is_admin(auth.uid()));

create policy video_topics_update_admin on public.video_topics
  for update using (public.is_admin(auth.uid()))
  with check (public.is_admin(auth.uid()));

grant select on table public.video_topics to anon, authenticated;
grant insert, update, delete on table public.video_topics to authenticated;

-- ----------------------------------------------------------------------------
-- Videos
-- ----------------------------------------------------------------------------
create table public.videos (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references auth.users (id) on delete set null,
  title text not null,
  description text,
  video_storage_path text,
  poster_storage_path text,
  video_public_path text,
  poster_public_path text,
  source_url text,
  topic text not null default 'bachata' references public.video_topics (name),
  genres text[] not null default '{}',
  difficulty int check (difficulty is null or (difficulty >= 1 and difficulty <= 6)),
  tags text[] not null default '{}',
  is_public boolean not null default true,
  requires_membership boolean not null default false,
  likes_count int not null default 0,
  dislikes_count int not null default 0,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint videos_media_source_chk check (
    (
      video_storage_path is not null
      and length(trim(video_storage_path)) > 0
    )
    or (
      video_public_path is not null
      and length(trim(video_public_path)) > 0
    )
  )
);

create index videos_public_idx on public.videos (is_public) where is_public = true;
create index videos_topic_idx on public.videos (topic);
create index videos_genres_gin_idx on public.videos using gin (genres);
create index videos_tags_gin_idx on public.videos using gin (tags);

drop trigger if exists videos_updated_at on public.videos;
create trigger videos_updated_at
  before update on public.videos
  for each row execute function public.set_updated_at();

-- ----------------------------------------------------------------------------
-- 태그 카탈로그 (API명 video_genres, 컬럼 genres[]와 연동)
-- ----------------------------------------------------------------------------
create table public.video_genres (
  name text primary key,
  sort_order int not null default 0,
  requires_membership boolean not null default false,
  created_at timestamptz not null default now()
);

alter table public.video_genres enable row level security;

create policy video_genres_select on public.video_genres
  for select using (true);

create policy video_genres_insert_admin on public.video_genres
  for insert with check (public.is_admin(auth.uid()));

create policy video_genres_delete_admin on public.video_genres
  for delete using (public.is_admin(auth.uid()));

create policy video_genres_update_admin on public.video_genres
  for update using (public.is_admin(auth.uid()))
  with check (public.is_admin(auth.uid()));

grant select on table public.video_genres to anon, authenticated;
grant insert, update, delete on table public.video_genres to authenticated;

create or replace function public.enforce_video_genres_catalog()
returns trigger language plpgsql
set search_path = public
as $$
begin
  if new.genres is not null
     and exists (
       select 1
       from unnest(new.genres) as x(gn)
       where not exists (
         select 1 from public.video_genres vg where vg.name = x.gn
       )
     )
  then
    raise exception 'genres must only contain names listed in video_genres';
  end if;
  return new;
end;
$$;

drop trigger if exists videos_enforce_genres_catalog on public.videos;
create trigger videos_enforce_genres_catalog
  before insert or update of genres on public.videos
  for each row execute function public.enforce_video_genres_catalog();

create or replace function public.video_genres_block_if_referenced()
returns trigger language plpgsql
set search_path = public
as $$
begin
  if exists (
    select 1 from public.videos v
    where old.name = any (v.genres)
  ) then
    raise exception 'genre "%" is still used on one or more videos', old.name;
  end if;
  return old;
end;
$$;

drop trigger if exists video_genres_block_delete_if_used on public.video_genres;
create trigger video_genres_block_delete_if_used
  before delete on public.video_genres
  for each row execute function public.video_genres_block_if_referenced();

-- ----------------------------------------------------------------------------
-- User data: favorites, marks, notes, comments
-- ----------------------------------------------------------------------------
create table public.video_favorites (
  user_id uuid not null references auth.users (id) on delete cascade,
  video_id uuid not null references public.videos (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, video_id)
);

create table public.video_reactions (
  user_id uuid not null references auth.users (id) on delete cascade,
  video_id uuid not null references public.videos (id) on delete cascade,
  kind text not null check (kind in ('like', 'dislike')),
  created_at timestamptz not null default now(),
  primary key (user_id, video_id)
);
create index video_reactions_video_idx on public.video_reactions (video_id);

create or replace function public.apply_video_reaction_count_deltas()
returns trigger language plpgsql
set search_path = public
as $$
declare
  vid uuid;
  d_like int := 0;
  d_dislike int := 0;
begin
  if tg_op = 'INSERT' then
    vid := new.video_id;
    if new.kind = 'like' then d_like := 1; else d_dislike := 1; end if;
  elsif tg_op = 'DELETE' then
    vid := old.video_id;
    if old.kind = 'like' then d_like := -1; else d_dislike := -1; end if;
  elsif tg_op = 'UPDATE' then
    vid := new.video_id;
    if old.kind is not distinct from new.kind then return new; end if;
    if old.kind = 'like' then
      d_like := -1;
      d_dislike := 1;
    else
      d_like := 1;
      d_dislike := -1;
    end if;
  end if;

  update public.videos v
  set
    likes_count = v.likes_count + d_like,
    dislikes_count = v.dislikes_count + d_dislike,
    updated_at = v.updated_at
  where v.id = vid;

  if tg_op = 'DELETE' then return old; end if;
  return new;
end;
$$;

drop trigger if exists video_reactions_sync_counts on public.video_reactions;
create trigger video_reactions_sync_counts
  after insert or update or delete on public.video_reactions
  for each row execute function public.apply_video_reaction_count_deltas();

create table public.video_marks (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.videos (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  t_seconds numeric not null default 0,
  label text not null,
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);
create index video_marks_video_user_idx on public.video_marks (video_id, user_id);

create table public.video_notes (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.videos (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  body text not null,
  t_seconds numeric,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);
drop trigger if exists video_notes_updated_at on public.video_notes;
create trigger video_notes_updated_at
  before update on public.video_notes
  for each row execute function public.set_updated_at();

create table public.video_comments (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.videos (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  author_display_name text,
  body text not null,
  created_at timestamptz not null default now()
);
create index video_comments_video_idx on public.video_comments (video_id, created_at desc);

create or replace function public.set_video_comment_author()
returns trigger language plpgsql security definer
set search_path = public
as $$
begin
  select p.display_name into new.author_display_name
  from public.profiles p where p.user_id = new.user_id;
  return new;
end;
$$;

drop trigger if exists video_comments_set_author on public.video_comments;
create trigger video_comments_set_author
  before insert on public.video_comments
  for each row execute function public.set_video_comment_author();

-- ----------------------------------------------------------------------------
-- RLS helpers (videos 행 필요)
-- 태그별 유료: video_genres.requires_membership 인 태그마다 "SKU"(예: a1, a3).
--   영상 genres 와 카탈로그 조인 → premium_tags; 사용자는 premium_tags ⊆ membership_tag_grants
--   (a1만 산 사람은 a1 영상만, a3 영상은 grants에 a3 필요; 영상에 a1+a3 둘 다 있으면 둘 다 필요)
-- 활성 membership_active_until 필수(게이트된 영상일 때)
-- 영상만 requires_membership 이고 유료 태그 없음 → 활성 멤버만 있으면 통과
-- ----------------------------------------------------------------------------
create or replace function public.user_can_access_video(v public.videos, uid uuid)
returns boolean language plpgsql stable security definer
set search_path = public
as $$
declare
  premium_tags text[];
  gated boolean;
begin
  if v.is_public is not true then
    return false;
  end if;
  if public.is_admin(uid) then
    return true;
  end if;

  select coalesce((
    select array_agg(vg.name)
    from unnest(v.genres) g
    inner join public.video_genres vg on vg.name = g and vg.requires_membership
  ), '{}')
  into premium_tags;

  gated := v.requires_membership or cardinality(premium_tags) > 0;

  if not gated then
    return true;
  end if;

  if uid is null or not public.has_active_membership(uid) then
    return false;
  end if;

  if cardinality(premium_tags) = 0 then
    return true;
  end if;

  return exists (
    select 1 from public.profiles p
    where p.user_id = uid
      and premium_tags <@ coalesce(p.membership_tag_grants, '{}')
  );
end;
$$;

create or replace function public.video_topics_block_if_referenced()
returns trigger language plpgsql
set search_path = public
as $$
begin
  if exists (select 1 from public.videos v where v.topic = old.name) then
    raise exception 'topic "%" is still used on videos', old.name;
  end if;
  return old;
end;
$$;

drop trigger if exists video_topics_block_delete_if_used on public.video_topics;
create trigger video_topics_block_delete_if_used
  before delete on public.video_topics
  for each row execute function public.video_topics_block_if_referenced();

-- ----------------------------------------------------------------------------
-- RLS
-- ----------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.videos enable row level security;
alter table public.video_favorites enable row level security;
alter table public.video_reactions enable row level security;
alter table public.video_marks enable row level security;
alter table public.video_notes enable row level security;
alter table public.video_comments enable row level security;

create policy profiles_select_own on public.profiles
  for select using (user_id = auth.uid() or public.is_admin(auth.uid()));
create policy profiles_update_own on public.profiles
  for update using (user_id = auth.uid()) with check (user_id = auth.uid());

-- 목록·상세 메타: 공개 영상은 비회원도 조회 가능 (재생/찜/반응 등은 user_can_access_video 로 별도 제한)
drop policy if exists videos_select on public.videos;
create policy videos_select on public.videos
  for select using (
    videos.is_public is true
    or public.is_admin(auth.uid())
  );

create policy videos_insert_admin on public.videos
  for insert with check (public.is_admin(auth.uid()));
create policy videos_update_admin on public.videos
  for update using (public.is_admin(auth.uid())) with check (public.is_admin(auth.uid()));
create policy videos_delete_admin on public.videos
  for delete using (public.is_admin(auth.uid()));

create policy video_favorites_select on public.video_favorites
  for select using (user_id = auth.uid());
create policy video_favorites_insert on public.video_favorites
  for insert with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_favorites.video_id and public.user_can_access_video(v, auth.uid())
    )
  );
create policy video_favorites_delete on public.video_favorites
  for delete using (user_id = auth.uid());

create policy video_reactions_select on public.video_reactions
  for select using (user_id = auth.uid());

create policy video_reactions_insert on public.video_reactions
  for insert with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_reactions.video_id
        and public.user_can_access_video(v, auth.uid())
    )
  );

create policy video_reactions_update on public.video_reactions
  for update using (user_id = auth.uid())
  with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_reactions.video_id
        and public.user_can_access_video(v, auth.uid())
    )
  );

create policy video_reactions_delete on public.video_reactions
  for delete using (user_id = auth.uid());

grant select, insert, update, delete on table public.video_reactions to authenticated;

create policy video_marks_select on public.video_marks
  for select using (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_marks.video_id and public.user_can_access_video(v, auth.uid())
    )
  );
create policy video_marks_insert on public.video_marks
  for insert with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_marks.video_id and public.user_can_access_video(v, auth.uid())
    )
  );
create policy video_marks_update on public.video_marks
  for update using (user_id = auth.uid());
create policy video_marks_delete on public.video_marks
  for delete using (user_id = auth.uid());

create policy video_notes_select on public.video_notes
  for select using (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_notes.video_id and public.user_can_access_video(v, auth.uid())
    )
  );
create policy video_notes_insert on public.video_notes
  for insert with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_notes.video_id and public.user_can_access_video(v, auth.uid())
    )
  );
create policy video_notes_update on public.video_notes
  for update using (user_id = auth.uid());
create policy video_notes_delete on public.video_notes
  for delete using (user_id = auth.uid());

drop policy if exists video_comments_select on public.video_comments;
create policy video_comments_select on public.video_comments
  for select using (
    exists (
      select 1 from public.videos v
      where v.id = video_comments.video_id
        and v.is_public is true
    )
  );
create policy video_comments_insert on public.video_comments
  for insert with check (
    user_id = auth.uid()
    and exists (
      select 1 from public.videos v
      where v.id = video_comments.video_id and public.user_can_access_video(v, auth.uid())
    )
  );
create policy video_comments_delete on public.video_comments
  for delete using (user_id = auth.uid() or public.is_admin(auth.uid()));

-- PostgREST: anon 키로 공개 목록·댓글 조회 (RLS가 행 필터)
grant select on table public.videos to anon, authenticated;
grant select on table public.video_comments to anon, authenticated;
