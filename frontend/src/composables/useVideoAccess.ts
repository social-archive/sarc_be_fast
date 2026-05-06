import type { Profile, Video, VideoGenre } from '@/types/db'

function premiumGenreNamesOnVideo(video: Video, genreCatalog: VideoGenre[]): string[] {
  const premium = new Set(genreCatalog.filter((g) => g.requires_membership).map((g) => g.name))
  return (video.genres ?? []).filter((name) => premium.has(name))
}

/** 서버 `user_can_access_video` 와 동일한 기준(클라 재생·UI용) */
export function canAccessVideoPlayback(
  video: Video | null | undefined,
  profile: Profile | null,
  genreCatalog: VideoGenre[],
  isAdmin: boolean,
): boolean {
  if (!video?.is_public) return false
  if (isAdmin) return true
  const premium = premiumGenreNamesOnVideo(video, genreCatalog)
  const gated = video.requires_membership || premium.length > 0
  if (!gated) return true
  const until = profile?.membership_active_until
  if (!until || new Date(until) <= new Date()) return false
  if (premium.length === 0) return true
  const grants = new Set(profile?.membership_tag_grants ?? [])
  return premium.every((p) => grants.has(p))
}

/** 멤버십 전용 태그이면서 현재 사용자에게 grant 없으면 블러 */
export function isGenreNameBlurred(
  genreName: string,
  genreCatalog: VideoGenre[],
  profile: Profile | null,
  isAdmin: boolean,
): boolean {
  if (isAdmin) return false
  const meta = genreCatalog.find((g) => g.name === genreName)
  if (!meta?.requires_membership) return false
  const until = profile?.membership_active_until
  if (!until || new Date(until) <= new Date()) return true
  const grants = profile.membership_tag_grants ?? []
  return !grants.includes(genreName)
}
