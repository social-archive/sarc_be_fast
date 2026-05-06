import { ref, watch, type Ref } from 'vue'
import { publicAssetUrl } from '@/utils/publicAsset'
import { requireSupabase } from '@/utils/supabase'
import type { Video } from '@/types/db'

/** 재생 URL: `public/` 정적 경로 우선 → Storage(레거시). `playbackAllowed`가 false면 URL을 만들지 않음. */
export function useVideoPlayback(
  video: Ref<Video | null | undefined>,
  playbackAllowed: Ref<boolean> = ref(true),
) {
  const videoUrl = ref<string | null>(null)
  const loading = ref(false)
  const error = ref<string | null>(null)

  async function resolve() {
    const v = video.value
    videoUrl.value = null
    error.value = null
    if (!v) return
    if (!playbackAllowed.value) {
      loading.value = false
      return
    }

    const pub = v.video_public_path?.trim()
    const storagePath = v.video_storage_path?.trim()
    if (!pub && !storagePath) {
      error.value = '재생 경로가 없습니다.'
      return
    }

    if (pub) {
      loading.value = true
      try {
        videoUrl.value = publicAssetUrl(pub)
      } catch (err: unknown) {
        error.value = err instanceof Error ? err.message : '미디어 URL 오류'
      } finally {
        loading.value = false
      }
      return
    }

    loading.value = true
    try {
      if (storagePath) {
        const sb = requireSupabase()
        const { data, error: e } = await sb.storage
          .from('video-assets')
          .createSignedUrl(storagePath, 3600)
        if (e) throw e
        videoUrl.value = data?.signedUrl ?? null
      }
    } catch (err: unknown) {
      error.value = err instanceof Error ? err.message : '미디어 URL 오류'
      videoUrl.value = null
    } finally {
      loading.value = false
    }
  }

  watch([video, playbackAllowed], resolve, { immediate: true })

  return { videoUrl, loading, error, refresh: resolve }
}
