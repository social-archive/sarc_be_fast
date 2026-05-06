<script setup lang="ts">
import { computed, defineAsyncComponent, onMounted, ref, watch } from 'vue'
import { useRoute, RouterLink } from 'vue-router'
import { useAuth } from '@/composables/useAuth'
import { isGenreNameBlurred } from '@/composables/useVideoAccess'
import { requireSupabase } from '@/utils/supabase'
import { publicAssetUrl, inferVideoMimeType } from '@/utils/publicAsset'

const VideoJsPlayer = defineAsyncComponent(() => import('@/components/VideoJsPlayer.vue'))
import { fetchVideoGenres } from '@/utils/videoGenres'
import { fetchVideoTopics, formatTopicLabel } from '@/utils/videoTopics'
import type { Video, VideoGenre, VideoTopic } from '@/types/db'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'
import { Skeleton } from '@/components/ui/skeleton'
import { ThumbsDown, ThumbsUp } from 'lucide-vue-next'

const route = useRoute()
const { user, profile, isAdmin } = useAuth()

const topicCatalog = ref<VideoTopic[]>([])
const TOPICS = computed(() => [
  { value: 'all', label: '전체' },
  ...topicCatalog.value.map((t) => ({ value: t.name, label: formatTopicLabel(t.name) })),
])

const videos = ref<Video[]>([])
const cardPreviewUrls = ref<Record<string, string>>({})
const favoriteIds = ref<Set<string>>(new Set())
const loading = ref(true)
const err = ref('')

const search = ref('')
const topic = ref('all')
const difficulty = ref('all')
const tagFilters = ref<string[]>([])
const favoritesOnly = computed(() => route.query.favorites === '1')

const catalogGenres = ref<VideoGenre[]>([])
const genreFilterOptions = computed(() => catalogGenres.value.map((g) => g.name))

const filtered = computed(() => {
  let list = [...videos.value]
  if (favoritesOnly.value && user.value) {
    list = list.filter((v) => favoriteIds.value.has(v.id))
  }
  if (tagFilters.value.length) {
    list = list.filter((v) =>
      tagFilters.value.some((t) =>
        (v.genres ?? []).some((x) => x.trim().toLowerCase() === t.toLowerCase()),
      ),
    )
  }
  const d = difficulty.value
  if (d && d !== 'all') list = list.filter((v) => String(v.difficulty ?? '') === d)
  const q = search.value.trim().toLowerCase()
  if (q) {
    list = list.filter(
      (v) =>
        v.title.toLowerCase().includes(q) ||
        v.tags.some((t) => t.toLowerCase().includes(q)) ||
        (v.genres ?? []).some((x) => x.toLowerCase().includes(q)) ||
        (v.description?.toLowerCase().includes(q) ?? false),
    )
  }
  return list
})

async function loadFavorites() {
  if (!user.value) {
    favoriteIds.value = new Set()
    return
  }
  const sb = requireSupabase()
  const { data, error } = await sb.from('video_favorites').select('video_id').eq('user_id', user.value.id)
  if (error) throw error
  favoriteIds.value = new Set((data ?? []).map((r: { video_id: string }) => r.video_id))
}

async function loadVideos() {
  if (favoritesOnly.value && !user.value) {
    videos.value = []
    favoriteIds.value = new Set()
    loading.value = false
    err.value = ''
    return
  }
  const sb = requireSupabase()
  loading.value = true
  err.value = ''
  try {
    if (favoritesOnly.value && user.value) {
      const { data, error } = await sb
        .from('video_favorites')
        .select('video_id, videos (*)')
        .eq('user_id', user.value.id)
      if (error) throw error
      videos.value = (data ?? [])
        .map((row: { videos: Video | Video[] | null }) => {
          const x = row.videos
          return Array.isArray(x) ? (x[0] ?? null) : x
        })
        .filter((v): v is Video => v != null)
    } else {
      let q = sb.from('videos').select('*').eq('is_public', true).order('created_at', { ascending: false })
      const t = topic.value.trim()
      if (t && t !== 'all') q = q.eq('topic', t)
      const { data, error } = await q
      if (error) throw error
      videos.value = (data ?? []) as Video[]
      await loadFavorites()
    }
  } catch (e: unknown) {
    err.value = e instanceof Error ? e.message : '목록을 불러오지 못했습니다.'
    videos.value = []
  } finally {
    loading.value = false
  }
}

async function loadCardPreviewUrls() {
  cardPreviewUrls.value = {}
  if (!videos.value.length) return
  const sb = requireSupabase()
  const next: Record<string, string> = {}
  await Promise.all(
    videos.value.map(async (v) => {
      const pub = v.video_public_path?.trim().replace(/^\/+/, '')
      if (pub) {
        next[v.id] = publicAssetUrl(pub)
        return
      }
      const sp = v.video_storage_path?.trim()
      if (sp) {
        const { data } = await sb.storage.from('video-assets').createSignedUrl(sp, 3600)
        if (data?.signedUrl) next[v.id] = data.signedUrl
      }
    }),
  )
  cardPreviewUrls.value = next
}

async function loadGenreCatalog() {
  const sb = requireSupabase()
  catalogGenres.value = await fetchVideoGenres(sb)
}

async function loadTopicCatalog() {
  const sb = requireSupabase()
  topicCatalog.value = await fetchVideoTopics(sb)
}

function toggleTagFilter(name: string) {
  const set = new Set(tagFilters.value)
  if (set.has(name)) set.delete(name)
  else set.add(name)
  tagFilters.value = [...set]
}

onMounted(async () => {
  await Promise.all([loadGenreCatalog(), loadTopicCatalog(), loadVideos()])
})
watch(
  () => [route.query.favorites, user.value?.id, topic.value],
  () => loadVideos(),
)
watch(videos, loadCardPreviewUrls, { deep: true })
</script>

<template>
  <div class="mx-auto max-w-5xl space-y-6 px-4 py-8">
    <div>
      <h1 class="text-2xl font-bold tracking-tight">
        {{ favoritesOnly ? '찜한 동작' : '동작 카탈로그' }}
      </h1>
      <p class="mt-1 text-sm text-muted-foreground">
        홈에서 바로 쓰는 종목·태그·난이도 정리 튜토리얼입니다. 찜·댓글·연습 메모·좋아요는 로그인 후 이용해 주세요.
      </p>
      <p v-if="favoritesOnly && !user" class="mt-2 text-sm text-destructive">
        찜 목록은 로그인 후 이용할 수 있습니다.
      </p>
    </div>

    <Card>
      <CardContent class="flex flex-col gap-4 pt-6 sm:flex-row sm:flex-wrap">
        <div class="min-w-[200px] flex-1 space-y-2">
          <Label for="q">검색</Label>
          <Input id="q" v-model="search" type="search" placeholder="제목·태그·설명" />
        </div>
        <div class="w-full min-w-[140px] space-y-2 sm:w-40">
          <Label>종목</Label>
          <Select v-model="topic" @update:model-value="loadVideos">
            <SelectTrigger>
              <SelectValue placeholder="종목" />
            </SelectTrigger>
            <SelectContent>
              <SelectItem v-for="o in TOPICS" :key="o.value" :value="o.value">
                {{ o.label }}
              </SelectItem>
            </SelectContent>
          </Select>
        </div>
        <div class="w-full min-w-[120px] space-y-2 sm:w-36">
          <Label>난이도</Label>
          <Select v-model="difficulty">
            <SelectTrigger>
              <SelectValue placeholder="전체" />
            </SelectTrigger>
            <SelectContent>
              <SelectItem value="all">전체</SelectItem>
              <SelectItem v-for="n in 6" :key="n" :value="String(n)">{{ n }}</SelectItem>
            </SelectContent>
          </Select>
        </div>
        <div class="min-w-[160px] flex-1 space-y-2">
          <Label for="g">태그 <span class="font-normal text-muted-foreground">(복수 선택)</span></Label>
          <div class="flex flex-wrap gap-2">
            <Button
              v-for="g in genreFilterOptions"
              :key="g"
              type="button"
              size="sm"
              :variant="tagFilters.includes(g) ? 'default' : 'outline'"
              :class="{ 'blur-sm select-none': isGenreNameBlurred(g, catalogGenres, profile, isAdmin()) }"
              @click="toggleTagFilter(g)"
            >
              {{ g }}
            </Button>
          </div>
        </div>
      </CardContent>
    </Card>

    <div v-if="loading" class="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
      <Skeleton v-for="i in 6" :key="i" class="aspect-[4/3] max-h-80 rounded-lg" />
    </div>
    <p v-else-if="err" class="text-sm text-destructive">{{ err }}</p>
    <p v-else-if="!filtered.length" class="text-sm text-muted-foreground">표시할 동작이 없습니다.</p>
    <div v-else class="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
      <Card v-for="v in filtered" :key="v.id" class="h-full gap-0 overflow-hidden p-0 py-0 transition-shadow hover:shadow-md">
        <RouterLink
          :to="`/videos/${v.id}`"
          class="group border-border/80 block shrink-0 border-b px-3 py-3 transition-colors hover:bg-muted/30"
        >
          <h2 class="font-semibold leading-snug group-hover:underline">{{ v.title }}</h2>
          <div v-if="(v.genres ?? []).length" class="mt-1.5 flex flex-wrap gap-1">
            <Badge
              v-for="gg in v.genres ?? []"
              :key="gg"
              variant="secondary"
              class="text-[11px]"
              :class="{ 'blur-sm select-none': isGenreNameBlurred(gg, catalogGenres, profile, isAdmin()) }"
            >
              {{ gg }}
            </Badge>
          </div>
          <div
            class="mt-2 flex items-center gap-2 text-xs text-muted-foreground"
            :class="v.difficulty != null ? 'justify-between' : 'justify-end'"
          >
            <Badge
              v-if="v.difficulty != null"
              variant="outline"
              class="pointer-events-none shrink-0 tabular-nums text-[11px]"
              >Lv{{ v.difficulty }}</Badge
            >
            <div class="flex shrink-0 items-center gap-3 tabular-nums">
              <span class="inline-flex items-center gap-1">
                <ThumbsUp class="size-3.5 opacity-80" />
                <span>{{ v.likes_count ?? 0 }}</span>
              </span>
              <span class="inline-flex items-center gap-1">
                <ThumbsDown class="size-3.5 opacity-80" />
                <span>{{ v.dislikes_count ?? 0 }}</span>
              </span>
            </div>
          </div>
        </RouterLink>
        <div class="flex min-h-0 flex-1 flex-col" @click.stop>
          <VideoJsPlayer
            v-if="cardPreviewUrls[v.id]"
            :key="cardPreviewUrls[v.id]"
            :src="cardPreviewUrls[v.id]"
            :mime-type="inferVideoMimeType(cardPreviewUrls[v.id])"
            compact
            :muted="true"
            autoplay="muted"
            object-fit="contain"
          >
            <template v-if="user && favoriteIds.has(v.id)" #overlay>
              <span class="absolute right-2 top-2 rounded bg-background/90 px-2 py-0.5 text-xs font-medium text-primary">
                찜
              </span>
            </template>
          </VideoJsPlayer>
        </div>
      </Card>
    </div>
  </div>
</template>
