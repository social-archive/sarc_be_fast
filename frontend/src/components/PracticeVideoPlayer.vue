<script setup lang="ts">
import { computed } from 'vue'
import { inferVideoMimeType } from '@/utils/publicAsset'
import { Skeleton } from '@/components/ui/skeleton'
import VideoJsPlayer from '@/components/VideoJsPlayer.vue'

const props = defineProps<{
  videoUrl: string | null
  loading?: boolean
  error?: string | null
  /** 멤버십 등으로 재생 불가 — 스켈레론 대신 안내 */
  playbackLocked?: boolean
}>()

const videoSourceType = computed(() =>
  props.videoUrl ? inferVideoMimeType(props.videoUrl) : undefined,
)
</script>

<template>
  <div class="space-y-4">
    <p v-if="error" class="text-sm text-destructive">{{ error }}</p>
    <div
      v-else-if="playbackLocked && !videoUrl && !loading"
      class="flex aspect-video flex-col items-center justify-center gap-2 rounded-lg border border-dashed border-border bg-muted/80 px-6 text-center"
    >
      <p class="text-sm font-medium">이 영상은 멤버십(또는 해당 태그 권한)이 있어야 재생할 수 있습니다.</p>
      <p class="max-w-sm text-xs text-muted-foreground">
        목록과 설명은 볼 수 있으며, 로그인 후 멤버십·태그 권한이 있으면 전체 영상이 재생됩니다.
      </p>
    </div>
    <div v-else-if="loading || !videoUrl" class="flex aspect-video items-center justify-center rounded-lg bg-muted">
      <Skeleton class="size-full rounded-lg" />
    </div>
    <VideoJsPlayer
      v-else
      :key="videoUrl"
      :src="videoUrl"
      :mime-type="videoSourceType"
      object-fit="contain"
    />
  </div>
</template>
