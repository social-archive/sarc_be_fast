-- Dance PWA: profiles, videos, marks, notes, favorites + RLS
-- Run in Supabase SQL Editor or via `supabase db push` after linking project.

create extension if not exists "pgcrypto";

-- Profiles (linked to auth.users)
create table public.profiles (
  user_id uuid primary key references auth.users (id) on delete cascade,
  display_name text,
  role text not null default 'user' check (role in ('user', 'admin')),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index profiles_role_idx on public.profiles (role);

create table public.videos (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid not null references auth.users (id) on delete restrict,
  title text not null,
  youtube_video_id text not null,
  thumbnail_url text,
  og_description text,
  is_public boolean not null default true,
  genres text[] not null default '{}',
  difficulty integer check (difficulty is null or (difficulty >= 1 and difficulty <= 6)),
  tags text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index videos_public_idx on public.videos (is_public) where is_public = true;
create index videos_genres_gin_idx on public.videos using gin (genres);
create index videos_youtube_idx on public.videos (youtube_video_id);

create table public.video_marks (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.videos (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  t_seconds numeric not null check (t_seconds >= 0),
  label text not null default '',
  sort_order int not null default 0,
  created_at timestamptz not null default now()
);

create index video_marks_video_user_idx on public.video_marks (video_id, user_id);

create table public.video_notes (
  id uuid primary key default gen_random_uuid(),
  video_id uuid not null references public.videos (id) on delete cascade,
  user_id uuid not null references auth.users (id) on delete cascade,
  body text not null default '',
  t_seconds numeric check (t_seconds is null or t_seconds >= 0),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index video_notes_video_user_idx on public.video_notes (video_id, user_id);

create table public.video_favorites (
  user_id uuid not null references auth.users (id) on delete cascade,
  video_id uuid not null references public.videos (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, video_id)
);

-- Timestamp touch
create or replace function public.set_updated_at()
returns trigger language plpgsql as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

create trigger profiles_updated_at before update on public.profiles
  for each row execute function public.set_updated_at();

create trigger videos_updated_at before update on public.videos
  for each row execute function public.set_updated_at();

create trigger video_notes_updated_at before update on public.video_notes
  for each row execute function public.set_updated_at();

-- New user -> profile row
create or replace function public.handle_new_user()
returns trigger language plpgsql security definer
set search_path = public as $$
begin
  insert into public.profiles (user_id, display_name)
  values (new.id, coalesce(new.raw_user_meta_data->>'display_name', split_part(new.email, '@', 1)));
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Admin check (security definer; only reads profiles)
create or replace function public.is_admin(uid uuid)
returns boolean language sql stable security definer
set search_path = public as $$
  select exists (
    select 1 from public.profiles p
    where p.user_id = uid and p.role = 'admin'
  );
$$;

-- Video visibility: anon + auth can read public videos; authenticated also private if owner or admin
create or replace function public.can_view_video(v public.videos)
returns boolean language plpgsql stable as $$
declare
  uid uuid := auth.uid();
begin
  if v.is_public then return true; end if;
  if uid is null then return false; end if;
  if v.owner_id = uid then return true; end if;
  return public.is_admin(uid);
end;
$$;

alter table public.profiles enable row level security;
alter table public.videos enable row level security;
alter table public.video_marks enable row level security;
alter table public.video_notes enable row level security;
alter table public.video_favorites enable row level security;

-- Profiles
create policy profiles_select_own on public.profiles
  for select using (auth.uid() = user_id);

create policy profiles_update_own on public.profiles
  for update using (auth.uid() = user_id)
  with check (auth.uid() = user_id);

-- Videos: read
create policy videos_select_visible on public.videos
  for select using (public.can_view_video(videos));

-- Videos: write (admins only)
create policy videos_insert_admin on public.videos
  for insert with check (public.is_admin(auth.uid()));

create policy videos_update_admin on public.videos
  for update using (public.is_admin(auth.uid()));

create policy videos_delete_admin on public.videos
  for delete using (public.is_admin(auth.uid()));

-- Helpers for child tables referencing video visibility
create or replace function public.user_can_access_video_vid(vid uuid)
returns boolean language sql stable as $$
  select exists (
    select 1 from public.videos v
    where v.id = vid and public.can_view_video(v)
  );
$$;

-- Marks: own rows only, video visible
create policy video_marks_select on public.video_marks
  for select using (user_id = auth.uid() and public.user_can_access_video_vid(video_id));

create policy video_marks_insert on public.video_marks
  for insert with check (user_id = auth.uid() and public.user_can_access_video_vid(video_id));

create policy video_marks_update on public.video_marks
  for update using (user_id = auth.uid())
  with check (user_id = auth.uid() and public.user_can_access_video_vid(video_id));

create policy video_marks_delete on public.video_marks
  for delete using (user_id = auth.uid());

-- Notes
create policy video_notes_select on public.video_notes
  for select using (user_id = auth.uid() and public.user_can_access_video_vid(video_id));

create policy video_notes_insert on public.video_notes
  for insert with check (user_id = auth.uid() and public.user_can_access_video_vid(video_id));

create policy video_notes_update on public.video_notes
  for update using (user_id = auth.uid())
  with check (user_id = auth.uid() and public.user_can_access_video_vid(video_id));

create policy video_notes_delete on public.video_notes
  for delete using (user_id = auth.uid());

-- Favorites (only for videos user can view)
create policy video_favorites_select on public.video_favorites
  for select using (user_id = auth.uid());

create policy video_favorites_insert on public.video_favorites
  for insert with check (
    user_id = auth.uid() and public.user_can_access_video_vid(video_id)
  );

create policy video_favorites_delete on public.video_favorites
  for delete using (user_id = auth.uid());

-- Service role bypasses RLS (used by FastAPI for OG reads on public rows only in app logic)
