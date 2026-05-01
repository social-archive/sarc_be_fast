-- 옛 스키마(videos.genre 텍스트)에서 옮길 때만 필요합니다. 새 001 적용 분은 건너뛰어도 됩니다.

alter table public.videos
  add column if not exists genres text[] not null default '{}';

do $$
begin
  if exists (
    select 1
    from information_schema.columns c
    where c.table_schema = 'public'
      and c.table_name = 'videos'
      and c.column_name = 'genre'
  ) then
    execute $u$
      update public.videos
      set genres = array[trim(genre)]::text[]
      where genre is not null and trim(genre) <> '';
    $u$;
    drop index if exists videos_genre_idx;
    alter table public.videos drop column genre;
  end if;
end
$$;

create index if not exists videos_genres_gin_idx on public.videos using gin (genres);
