import type { SupabaseClient } from '@supabase/supabase-js'
import type { VideoGenre } from '@/types/db'

/** 공개 태그 카탈로그 (DB: video_genres, RLS: 누구나 조회 가능) */
export async function fetchVideoGenres(sb: SupabaseClient): Promise<VideoGenre[]> {
  const { data, error } = await sb
    .from('video_genres')
    .select('name, sort_order, requires_membership, created_at')
    .order('sort_order', { ascending: true })
    .order('name', { ascending: true })
  if (error) throw error
  return (data ?? []) as VideoGenre[]
}
