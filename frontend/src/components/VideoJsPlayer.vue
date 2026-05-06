<script setup lang="ts">
import { computed, ref, shallowRef, watch } from 'vue'
import { VideoPlayer } from '@videojs-player/vue'
import type Player from 'video.js/dist/types/player'
import 'video.js/dist/video-js.css'
import { Button } from '@/components/ui/button'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import {
  ChevronLeft,
  ChevronRight,
  Maximize2,
  Pause,
  Play,
  RotateCcw,
  Repeat,
  Volume2,
  VolumeX,
} from 'lucide-vue-next'

const RATES = ['0.5', '0.75', '1', '1.25', '1.5'] as const

const props = withDefaults(
  defineProps<{
    src: string
    mimeType?: string
    compact?: boolean
    /** 기본 true — 브라우저 정책상 자동재생은 보통 음소거와 함께 */
    muted?: boolean
    objectFit?: 'contain' | 'cover'
    /** 미디어 박스 비율 (Tailwind aspect 유틸, 기본 16:9) */
    mediaAspectClass?: string
    /** 기본 `'muted'` — 브라우저 자동재생 정책에 맞춤 */
    autoplay?: boolean | 'muted' | 'play' | 'any'
  }>(),
  {
    compact: false,
    muted: true,
    objectFit: 'contain',
    mediaAspectClass: 'aspect-video',
    autoplay: 'muted',
  },
)

const localMuted = ref(props.muted)

watch(
  () => props.muted,
  (m) => {
    localMuted.value = m
  },
)

watch(
  () => props.src,
  () => {
    localMuted.value = props.muted
  },
)

const sources = computed(() => {
  const row: { src: string; type?: string } = { src: props.src }
  if (props.mimeType) row.type = props.mimeType
  return [row]
})

const rate = ref<string>('1')
const playbackRateNum = computed(() => Number.parseFloat(rate.value) || 1)
const loopOn = ref(false)
const playerRef = shallowRef<Player | null>(null)
const isPaused = ref(true)

const playerOptions = computed(() => ({
  bigPlayButton: false,
  inactivityTimeout: 0,
  autoplay: props.autoplay === false ? false : props.autoplay,
  normalizeAutoplay: props.autoplay !== false,
}))

let detachListeners: (() => void) | undefined

function onPlayerMount(payload: { player: Player }) {
  const p = payload.player
  playerRef.value = p
  const syncPlay = () => {
    isPaused.value = p.paused()
  }
  const syncMute = () => {
    localMuted.value = !!p.muted()
  }
  const tryAutoplay = () => {
    if (props.autoplay === false) return
    void p.play()?.catch(() => {})
  }
  let canplayAutoplayOff: (() => void) | undefined
  const onCanPlayAutoplay = () => {
    tryAutoplay()
    canplayAutoplayOff?.()
  }

  p.on('play', syncPlay)
  p.on('pause', syncPlay)
  p.on('ended', syncPlay)
  p.on('volumechange', syncMute)
  syncPlay()
  syncMute()

  if (props.autoplay !== false) {
    p.ready?.(() => {
      tryAutoplay()
    })
    p.on('canplay', onCanPlayAutoplay)
    canplayAutoplayOff = () => p.off('canplay', onCanPlayAutoplay)
  }

  detachListeners = () => {
    canplayAutoplayOff?.()
    p.off('play', syncPlay)
    p.off('pause', syncPlay)
    p.off('ended', syncPlay)
    p.off('volumechange', syncMute)
  }
}

function onPlayerUnmount() {
  detachListeners?.()
  detachListeners = undefined
  playerRef.value = null
}

function togglePlayPause() {
  const p = playerRef.value
  if (!p) return
  if (p.paused()) void p.play()
  else p.pause()
}

function restart() {
  const p = playerRef.value
  if (!p) return
  p.currentTime(0)
  void p.play()
}

function seekDelta(sec: number) {
  const p = playerRef.value
  if (!p) return
  const cur = p.currentTime() ?? 0
  p.currentTime(Math.max(0, cur + sec))
}

async function toggleFullscreen() {
  const p = playerRef.value
  if (!p) return
  try {
    if (p.isFullscreen()) await p.exitFullscreen()
    else await p.requestFullscreen()
  } catch {
    /* */
  }
}

function toggleMute() {
  const p = playerRef.value
  if (!p) return
  const next = !localMuted.value
  localMuted.value = next
  p.muted(next)
  if (!next && (p.volume() ?? 0) === 0) {
    p.volume(1)
  }
}

function rateLabel(r: string) {
  return r === '1' ? '1×' : `${r}×`
}

const videoShellClass = computed(() => {
  const fit = props.objectFit === 'cover' ? 'vjs-fit-cover' : 'vjs-fit-contain'
  if (props.compact) {
    return ['min-h-[10.5rem] flex-1 basis-0 rounded-t-lg', fit]
  }
  return ['rounded-lg', props.mediaAspectClass, fit]
})
</script>

<template>
  <div
    :class="[
      compact ? 'flex h-full min-h-0 flex-1 flex-col' : 'space-y-2',
      { 'vjs-custom-compact': compact },
    ]"
  >
    <div class="vjs-player-host relative w-full overflow-hidden bg-black" :class="videoShellClass">
      <VideoPlayer
        :sources="sources"
        :controls="false"
        :loop="loopOn"
        :muted="localMuted"
        :autoplay="autoplay"
        :playback-rate="playbackRateNum"
        :playsinline="true"
        :fill="true"
        :fluid="false"
        preload="metadata"
        class="vjs-player-el"
        :options="playerOptions"
        @mounted="onPlayerMount"
        @unmounted="onPlayerUnmount"
      />
      <div class="pointer-events-none absolute inset-0 z-[1]">
        <slot name="overlay" />
      </div>
    </div>

    <div
      class="flex min-h-10 flex-nowrap items-center gap-1 overflow-x-auto bg-card py-1.5 pl-2 pr-2 [scrollbar-width:thin]"
      :class="
        compact
          ? 'mt-auto shrink-0 rounded-b-xl border border-x-0 border-b-0 border-t text-xs'
          : 'rounded-lg border text-sm'
      "
    >
      <div class="flex shrink-0 items-center gap-1">
        <span
          class="whitespace-nowrap text-muted-foreground"
          :class="compact ? 'text-[10px]' : 'text-xs'"
          >속도</span
        >
        <Select v-model="rate">
          <SelectTrigger
            size="sm"
            :class="
              compact
                ? 'h-7 w-16 min-w-0 px-1.5 text-[11px] [&_svg]:size-3'
                : 'h-7 w-[4.75rem] px-2 text-xs [&_svg]:size-3'
            "
          >
            <SelectValue placeholder="속도" />
          </SelectTrigger>
          <SelectContent class="min-w-[4.5rem]">
            <SelectItem v-for="r in RATES" :key="r" :value="r" :class="compact ? 'py-1.5 text-xs' : 'text-sm'">
              {{ rateLabel(r) }}
            </SelectItem>
          </SelectContent>
        </Select>
      </div>

      <span class="mx-0.5 shrink-0 text-muted-foreground/40" aria-hidden="true">|</span>

      <Button
        type="button"
        :size="compact ? 'icon' : 'sm'"
        variant="secondary"
        class="shrink-0"
        :class="compact ? 'h-8 w-8' : ''"
        :title="isPaused ? '재생' : '일시정지'"
        @click="togglePlayPause"
      >
        <Play v-if="isPaused" class="size-4" />
        <Pause v-else class="size-4" />
      </Button>
      <Button
        type="button"
        :size="compact ? 'icon' : 'sm'"
        variant="secondary"
        class="shrink-0"
        :class="compact ? 'h-8 w-8' : ''"
        :title="localMuted ? '소리 켜기' : '음소거'"
        @click="toggleMute"
      >
        <VolumeX v-if="localMuted" class="size-4" />
        <Volume2 v-else class="size-4" />
      </Button>
      <Button
        type="button"
        :size="compact ? 'icon' : 'sm'"
        variant="secondary"
        class="shrink-0"
        :class="compact ? 'h-8 w-8' : ''"
        title="처음부터"
        @click="restart"
      >
        <RotateCcw class="size-4" />
      </Button>
      <Button
        type="button"
        :size="compact ? 'icon' : 'sm'"
        variant="outline"
        class="shrink-0"
        :class="compact ? 'h-8 w-8' : ''"
        title="0.1초 뒤로"
        @click="seekDelta(-0.1)"
      >
        <ChevronLeft class="size-4" />
      </Button>
      <Button
        type="button"
        :size="compact ? 'icon' : 'sm'"
        variant="outline"
        class="shrink-0"
        :class="compact ? 'h-8 w-8' : ''"
        title="0.1초 앞으로"
        @click="seekDelta(0.1)"
      >
        <ChevronRight class="size-4" />
      </Button>
      <Button
        type="button"
        :size="compact ? 'icon' : 'sm'"
        variant="outline"
        class="shrink-0"
        :class="compact ? 'h-8 w-8' : ''"
        title="전체 화면"
        @click="toggleFullscreen"
      >
        <Maximize2 class="size-4" />
      </Button>
      <Button
        type="button"
        :size="compact ? 'icon' : 'sm'"
        :variant="loopOn ? 'default' : 'outline'"
        class="shrink-0"
        :class="compact ? 'h-8 w-8' : ''"
        title="전체 루프"
        @click="loopOn = !loopOn"
      >
        <Repeat class="size-4" />
      </Button>
    </div>
  </div>
</template>

<style scoped>
/* 래퍼 안에서 플레이어가 16:9 영역을 꽉 채움 */
.vjs-player-host {
  position: relative;
}
.vjs-player-el {
  position: absolute;
  inset: 0;
  width: 100%;
  height: 100%;
  display: block;
}
.vjs-player-host :deep([data-vjs-player]) {
  width: 100%;
  height: 100%;
  position: relative;
}
.vjs-player-host :deep(.video-js) {
  width: 100% !important;
  height: 100% !important;
  padding: 0 !important;
}
.vjs-player-host :deep(.video-js .vjs-tech) {
  width: 100%;
  height: 100%;
  position: absolute;
  top: 0;
  left: 0;
}
.vjs-fit-contain :deep(.video-js .vjs-tech) {
  object-fit: contain;
}
.vjs-fit-cover :deep(.video-js .vjs-tech) {
  object-fit: cover;
}
/* 기본 UI 제거(children: [] 대신 CSS — tech는 유지됨) */
.vjs-player-host :deep(.vjs-control-bar),
.vjs-player-host :deep(.vjs-big-play-button),
.vjs-player-host :deep(.vjs-text-track-display) {
  display: none !important;
}
.vjs-player-host :deep(.vjs-modal-dialog),
.vjs-player-host :deep(.vjs-loading-spinner) {
  display: none !important;
}
.vjs-player-host :deep(.vjs-poster) {
  display: none;
}
</style>
