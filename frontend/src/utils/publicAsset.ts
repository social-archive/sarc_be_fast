/** URL 경로에서 확장자로 비디오 MIME 힌트 (WebM·MP4·Ogg 정도; 서명 URL도 끝에 확장자 있으면 동작) */
export function inferVideoMimeType(url: string): string | undefined {
  const path = url.split('?')[0].split('#')[0].toLowerCase()
  if (path.endsWith('.webm')) return 'video/webm'
  if (path.endsWith('.mp4') || path.endsWith('.m4v')) return 'video/mp4'
  if (path.endsWith('.ogv') || path.endsWith('.ogg')) return 'video/ogg'
  return undefined
}

/**
 * Vite `public/` 기준 상대 경로 → 브라우저 절대 URL (경로 세그먼트는 인코딩)
 * @param relative e.g. `videos/clip.webm` (앞 슬래시 없음 권장)
 */
export function publicAssetUrl(relative: string): string {
  const p = relative.replace(/^\/+/, '').trim()
  const encoded =
    p.length === 0 ? '' : p.split('/').map((seg) => encodeURIComponent(seg)).join('/')
  const base = import.meta.env.BASE_URL || '/'
  if (base === '/') return `/${encoded}`
  const prefix = base.endsWith('/') ? base.slice(0, -1) : base
  return `${prefix}/${encoded}`
}
