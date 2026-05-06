import type { SupabaseClient } from '@supabase/supabase-js'
import type { VideoTopic } from '@/types/db'

/** 공개 종목 카탈로그 (DB: video_topics, RLS: 누구나 조회 가능) */
export async function fetchVideoTopics(sb: SupabaseClient): Promise<VideoTopic[]> {
  const { data, error } = await sb
    .from('video_topics')
    .select('name, sort_order, created_at')
    .order('sort_order', { ascending: true })
    .order('name', { ascending: true })
  if (error) throw error
  return (data ?? []) as VideoTopic[]
}

/** 표시용 (예: bachata → Bachata) */
export function formatTopicLabel(name: string) {
  if (!name) return ''
  return name.charAt(0).toUpperCase() + name.slice(1)
}
