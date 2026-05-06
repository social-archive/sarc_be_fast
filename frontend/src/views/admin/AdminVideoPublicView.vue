<script setup lang="ts">
import { computed, onMounted, ref } from 'vue'
import { useRouter, RouterLink } from 'vue-router'
import { toast } from 'vue-sonner'
import { useAuth } from '@/composables/useAuth'
import { requireSupabase } from '@/utils/supabase'
import { publicAssetUrl, inferVideoMimeType } from '@/utils/publicAsset'
import { fetchVideoGenres } from '@/utils/videoGenres'
import { fetchVideoTopics, formatTopicLabel } from '@/utils/videoTopics'
import type { VideoGenre, VideoTopic } from '@/types/db'
import AdminGenreChecklist from '@/components/admin/AdminGenreChecklist.vue'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { Switch } from '@/components/ui/switch'
import {
  Select,
  SelectContent,
  SelectItem,
  SelectTrigger,
  SelectValue,
} from '@/components/ui/select'

const router = useRouter()
const { user } = useAuth()

const busy = ref(false)
const title = ref('')
const description = ref('')
const videoPublicPath = ref('')
const sourceUrl = ref('')
const topicCatalog = ref<VideoTopic[]>([])
const topic = ref('')
const genreCatalog = ref<VideoGenre[]>([])
const selectedGenres = ref<string[]>([])
const tags = ref('')
const difficulty = ref('2')
const isPublic = ref(true)
const requiresMembership = ref(false)

const previewVideoUrl = computed(() => {
  const p = videoPublicPath.value.trim().replace(/^\/+/, '')
  return p ? publicAssetUrl(p) : ''
})

const previewVideoMime = computed(() =>
  previewVideoUrl.value ? inferVideoMimeType(previewVideoUrl.value) : undefined,
)

onMounted(async () => {
  const sb = requireSupabase()
  try {
    const [genres, tops] = await Promise.all([fetchVideoGenres(sb), fetchVideoTopics(sb)])
    genreCatalog.value = genres
    topicCatalog.value = tops
    topic.value = tops[0]?.name ?? 'bachata'
    const hint = ['기본', 'Footwork'].filter((n) => genreCatalog.value.some((g) => g.name === n))
    if (hint.length) selectedGenres.value = [...hint]
  } catch {
    genreCatalog.value = []
    topicCatalog.value = []
    topic.value = 'bachata'
  }
})

async function submit() {
  if (!user.value) {
    toast.error('로그인이 필요합니다.')
    return
  }
  const vPath = videoPublicPath.value.trim().replace(/^\/+/, '')
  if (!title.value.trim() || !vPath) {
    toast.error('제목과 동영상 경로(public 기준)는 필수입니다.')
    return
  }
  const src = sourceUrl.value.trim()
  const source_url = src ? (/^https?:\/\//i.test(src) ? src : `https://${src}`) : null

  const sb = requireSupabase()
  busy.value = true
  try {
    const genreArr = [...selectedGenres.value]
    const tagArr = tags.value
      .split(',')
      .map((s) => s.trim())
      .filter(Boolean)

    const { error: iErr } = await sb.from('videos').insert({
      owner_id: user.value.id,
      title: title.value.trim(),
      description: description.value.trim() || null,
      video_storage_path: null,
      poster_storage_path: null,
      video_public_path: vPath,
      poster_public_path: null,
      source_url,
      topic: topic.value,
      genres: genreArr,
      tags: tagArr,
      difficulty: difficulty.value ? Number.parseInt(difficulty.value, 10) : null,
      is_public: isPublic.value,
      requires_membership: requiresMembership.value,
    })
    if (iErr) throw iErr

    toast.success('등록되었습니다. Git에 `public/` 파일을 커밋하고 배포까지 했는지 확인하세요.')
    await router.push('/videos')
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '실패')
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <p class="text-sm text-muted-foreground">
      <code class="rounded bg-muted px-1">frontend/public/</code>
      아래에 <strong>WebM(VP9·Opus 권장)</strong>·MP4 등을 두고, 여기에는
      <strong>public 기준 상대 경로</strong>만 입력합니다 (예:
      <code class="rounded bg-muted px-1">videos/foo.mp4</code>). 파일은 관리자 화면이 아니라 저장소에 추가한 뒤 빌드·배포에
      포함되어야 합니다.
      태그(카탈로그) 이름은
      <RouterLink to="/admin/genres" class="text-primary underline">태그 관리</RouterLink>
      에서, 종목은
      <RouterLink to="/admin/topics" class="text-primary underline">종목 관리</RouterLink>
      에서만 추가할 수 있습니다.
    </p>

    <Card>
      <CardHeader>
        <CardTitle>public 폴더 영상 등록</CardTitle>
        <CardDescription> 메타데이터와 경로를 입력합니다. </CardDescription>
      </CardHeader>
      <CardContent class="space-y-4">
        <div class="space-y-2">
          <Label for="vp">동영상 경로 (public 기준) *</Label>
          <Input id="vp" v-model="videoPublicPath" placeholder="videos/example.mp4" autocapitalize="off" />
        </div>

        <div v-if="previewVideoUrl" class="space-y-2 rounded-md border p-3">
          <p class="text-xs font-medium text-muted-foreground">미리보기 (재생 불가면 경로·MIME·배포 여부 확인)</p>
          <video
            v-if="previewVideoUrl"
            class="max-h-48 w-full rounded bg-muted object-contain"
            controls
            playsinline
            muted
            preload="metadata"
          >
            <source :src="previewVideoUrl" :type="previewVideoMime || undefined" />
          </video>
        </div>

        <div class="space-y-2">
          <Label for="t">제목 *</Label>
          <Input id="t" v-model="title" />
        </div>
        <div class="space-y-2">
          <Label for="d">설명</Label>
          <Textarea id="d" v-model="description" rows="3" />
        </div>
        <div class="space-y-2">
          <Label for="src">원본 링크 (선택)</Label>
          <Input
            id="src"
            v-model="sourceUrl"
            type="url"
            placeholder="https://…"
            inputmode="url"
            autocapitalize="off"
          />
          <p class="text-xs text-muted-foreground">YouTube·블로그 등 참고 URL. 비우면 표시하지 않습니다.</p>
        </div>
        <div class="grid gap-4 sm:grid-cols-2">
          <div class="space-y-2">
            <Label>종목</Label>
            <Select v-model="topic">
              <SelectTrigger><SelectValue placeholder="종목" /></SelectTrigger>
              <SelectContent>
                <SelectItem v-for="t in topicCatalog" :key="t.name" :value="t.name">
                  {{ formatTopicLabel(t.name) }}
                </SelectItem>
              </SelectContent>
            </Select>
          </div>
          <div class="space-y-2">
            <Label>난이도 (1–6)</Label>
            <Select v-model="difficulty">
              <SelectTrigger><SelectValue /></SelectTrigger>
              <SelectContent>
                <SelectItem v-for="n in 6" :key="n" :value="String(n)">{{ n }}</SelectItem>
              </SelectContent>
            </Select>
          </div>
        </div>
        <div class="space-y-2">
          <Label>태그 <span class="font-normal text-muted-foreground">(카탈로그, 복수 선택)</span></Label>
          <AdminGenreChecklist v-model="selectedGenres" :genres="genreCatalog" />
        </div>
        <div class="space-y-2">
          <Label for="tg">키워드 <span class="font-normal text-muted-foreground">(쉼표 구분, 자유 입력)</span></Label>
          <Input id="tg" v-model="tags" placeholder="예: 느린, 입문" />
        </div>
        <div class="flex flex-wrap items-center gap-6">
          <div class="flex items-center gap-2">
            <Switch id="pub" v-model:checked="isPublic" />
            <Label for="pub" class="font-normal">공개</Label>
          </div>
          <div class="flex items-center gap-2">
            <Switch id="mem" v-model:checked="requiresMembership" />
            <Label for="mem" class="font-normal">멤버십 필요</Label>
          </div>
        </div>

        <Button type="button" :disabled="busy" @click="submit">
          {{ busy ? '저장 중…' : 'DB에 등록' }}
        </Button>
      </CardContent>
    </Card>
  </div>
</template>
