export type Profile = {
  user_id: string
  display_name: string | null
  role: 'user' | 'admin'
  membership_active_until: string | null
  /** 태그별 구매·부여: 예) a1만 산 사람은 ['a1'], a3는 ['a3']. 영상에 붙은 모든 유료 태그명이 여기 포함돼야 풀 열람 */
  membership_tag_grants: string[]
}

export type VideoGenre = {
  name: string
  sort_order: number
  /** true면 이 태그명을 membership_tag_grants 에 가진 사용자만(활성 멤버십 시) 해당 태그가 붙은 영상 풀 열람 */
  requires_membership: boolean
  created_at?: string
}

export type VideoTopic = {
  name: string
  sort_order: number
  created_at?: string
}

export type Video = {
  id: string
  owner_id: string | null
  title: string
  description: string | null
  /** Supabase Storage `video-assets` 버킷 내 객체 경로 (레거시) */
  video_storage_path: string | null
  poster_storage_path: string | null
  /** Vite `public/` 기준 상대 경로 (예: `videos/foo.webm`) */
  video_public_path: string | null
  poster_public_path: string | null
  /** 원본·참고 URL (YouTube 등, 선택) */
  source_url: string | null
  topic: string
  genres: string[]
  difficulty: number | null
  tags: string[]
  is_public: boolean
  requires_membership: boolean
  likes_count: number
  dislikes_count: number
  created_at: string
  updated_at: string
}

export type VideoMark = {
  id: string
  video_id: string
  user_id: string
  t_seconds: number
  label: string
  sort_order: number
  created_at: string
}

export type VideoNote = {
  id: string
  video_id: string
  user_id: string
  body: string
  t_seconds: number | null
  created_at: string
  updated_at: string
}

export type VideoComment = {
  id: string
  video_id: string
  user_id: string
  author_display_name: string | null
  body: string
  created_at: string
}
