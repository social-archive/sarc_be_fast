<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRoute } from 'vue-router'
import { toast } from 'vue-sonner'
import { useAuth } from '@/composables/useAuth'
import { canAccessVideoPlayback, isGenreNameBlurred } from '@/composables/useVideoAccess'
import { requireSupabase } from '@/utils/supabase'
import { fetchVideoGenres } from '@/utils/videoGenres'
import type { Video, VideoMark, VideoNote, VideoComment, VideoGenre } from '@/types/db'
import { useVideoPlayback } from '@/composables/useVideoPlayback'
import PracticeVideoPlayer from '@/components/PracticeVideoPlayer.vue'
import { Badge } from '@/components/ui/badge'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Textarea } from '@/components/ui/textarea'
import { Separator } from '@/components/ui/separator'
import { Skeleton } from '@/components/ui/skeleton'
import { ThumbsDown, ThumbsUp } from 'lucide-vue-next'

const route = useRoute()
const { user, profile, isAdmin } = useAuth()
const videoId = computed(() => route.params.id as string)

const catalogGenres = ref<VideoGenre[]>([])
const video = ref<Video | null>(null)
const sourceLinkHref = computed(() => {
  const s = video.value?.source_url?.trim()
  if (!s) return ''
  return /^https?:\/\//i.test(s) ? s : `https://${s}`
})
const canPlay = computed(() =>
  canAccessVideoPlayback(video.value, profile.value, catalogGenres.value, isAdmin()),
)
const playbackLocked = computed(() => !!video.value && !canPlay.value)

const { videoUrl, loading: mediaLoading, error: mediaError } = useVideoPlayback(video, canPlay)
const marks = ref<VideoMark[]>([])
const notes = ref<VideoNote[]>([])
const comments = ref<VideoComment[]>([])
const isFavorite = ref(false)
const myReaction = ref<'like' | 'dislike' | null>(null)
const loading = ref(true)
const err = ref('')

const newMarkLabel = ref('')
const newMarkT = ref(0)
const newNoteBody = ref('')
const newNoteT = ref<number | undefined>(undefined)
const newCommentBody = ref('')

async function loadAll() {
  const id = videoId.value
  loading.value = true
  err.value = ''
  const sb = requireSupabase()
  try {
    if (!catalogGenres.value.length) {
      catalogGenres.value = await fetchVideoGenres(sb)
    }
    const { data: vrow, error: ve } = await sb.from('videos').select('*').eq('id', id).maybeSingle()
    if (ve) throw ve
    if (!vrow) {
      video.value = null
      err.value = '이 동작을 찾을 수 없거나 접근 권한이 없습니다.'
      return
    }
    video.value = vrow as Video

    const { data: cRows, error: ce } = await sb
      .from('video_comments')
      .select('*')
      .eq('video_id', id)
      .order('created_at', { ascending: true })
    if (ce) throw ce
    comments.value = (cRows ?? []) as VideoComment[]

    const uid = user.value?.id
    if (!uid) {
      marks.value = []
      notes.value = []
      isFavorite.value = false
      myReaction.value = null
      return
    }

    const [mRes, nRes, fRes, rRes] = await Promise.all([
      sb.from('video_marks').select('*').eq('video_id', id).eq('user_id', uid).order('sort_order'),
      sb
        .from('video_notes')
        .select('*')
        .eq('video_id', id)
        .eq('user_id', uid)
        .order('created_at', { ascending: false }),
      sb.from('video_favorites').select('video_id').eq('video_id', id).eq('user_id', uid).maybeSingle(),
      sb.from('video_reactions').select('kind').eq('video_id', id).eq('user_id', uid).maybeSingle(),
    ])
    if (mRes.error) throw mRes.error
    if (nRes.error) throw nRes.error
    if (fRes.error) throw fRes.error
    if (rRes.error) throw rRes.error
    marks.value = (mRes.data ?? []) as VideoMark[]
    notes.value = (nRes.data ?? []) as VideoNote[]
    isFavorite.value = !!fRes.data
    const k = rRes.data?.kind
    myReaction.value = k === 'like' || k === 'dislike' ? k : null
  } catch (e: unknown) {
    err.value = e instanceof Error ? e.message : '오류가 발생했습니다.'
    video.value = null
  } finally {
    loading.value = false
  }
}

watch(videoId, loadAll, { immediate: true })
watch(
  () => user.value?.id,
  () => loadAll(),
)

async function refreshVideoCounts() {
  if (!video.value) return
  const sb = requireSupabase()
  const { data, error } = await sb
    .from('videos')
    .select('likes_count, dislikes_count')
    .eq('id', video.value.id)
    .single()
  if (error) return
  if (data) {
    video.value = {
      ...video.value,
      likes_count: data.likes_count ?? 0,
      dislikes_count: data.dislikes_count ?? 0,
    }
  }
}

async function setReaction(next: 'like' | 'dislike') {
  if (!user.value || !video.value) {
    toast.error('로그인이 필요합니다.')
    return
  }
  const sb = requireSupabase()
  const vid = video.value.id
  const uid = user.value.id
  try {
    if (myReaction.value === next) {
      const { error } = await sb.from('video_reactions').delete().eq('video_id', vid).eq('user_id', uid)
      if (error) throw error
      myReaction.value = null
    } else {
      const { error } = await sb
        .from('video_reactions')
        .upsert({ user_id: uid, video_id: vid, kind: next }, { onConflict: 'user_id,video_id' })
      if (error) throw error
      myReaction.value = next
    }
    await refreshVideoCounts()
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '실패')
  }
}

async function toggleFavorite() {
  if (!user.value || !video.value) return
  const sb = requireSupabase()
  const vid = video.value.id
  const uid = user.value.id
  try {
    if (isFavorite.value) {
      const { error } = await sb.from('video_favorites').delete().eq('video_id', vid).eq('user_id', uid)
      if (error) throw error
      isFavorite.value = false
      toast.success('찜 해제')
    } else {
      const { error } = await sb.from('video_favorites').insert({ video_id: vid, user_id: uid })
      if (error) throw error
      isFavorite.value = true
      toast.success('찜했습니다')
    }
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '실패')
  }
}

async function addMark() {
  if (!user.value || !video.value || !newMarkLabel.value.trim()) return
  const sb = requireSupabase()
  const payload = {
    video_id: video.value.id,
    user_id: user.value.id,
    t_seconds: newMarkT.value,
    label: newMarkLabel.value.trim(),
    sort_order: marks.value.length,
  }
  const { data, error } = await sb.from('video_marks').insert(payload).select('*').single()
  if (error) {
    toast.error(error.message)
    return
  }
  marks.value = [...marks.value, data as VideoMark]
  newMarkLabel.value = ''
  toast.success('마크 추가')
}

async function removeMark(id: string) {
  const sb = requireSupabase()
  const { error } = await sb.from('video_marks').delete().eq('id', id)
  if (error) {
    toast.error(error.message)
    return
  }
  marks.value = marks.value.filter((m) => m.id !== id)
}

async function addNote() {
  if (!user.value || !video.value || !newNoteBody.value.trim()) return
  const sb = requireSupabase()
  const { data, error } = await sb
    .from('video_notes')
    .insert({
      video_id: video.value.id,
      user_id: user.value.id,
      body: newNoteBody.value.trim(),
      t_seconds: newNoteT.value ?? null,
    })
    .select('*')
    .single()
  if (error) {
    toast.error(error.message)
    return
  }
  notes.value = [data as VideoNote, ...notes.value]
  newNoteBody.value = ''
  newNoteT.value = undefined
  toast.success('메모 저장')
}

async function removeNote(id: string) {
  const sb = requireSupabase()
  const { error } = await sb.from('video_notes').delete().eq('id', id)
  if (error) {
    toast.error(error.message)
    return
  }
  notes.value = notes.value.filter((n) => n.id !== id)
}

async function addComment() {
  if (!user.value || !video.value || !newCommentBody.value.trim()) return
  const sb = requireSupabase()
  const { data, error } = await sb
    .from('video_comments')
    .insert({
      video_id: video.value.id,
      user_id: user.value.id,
      body: newCommentBody.value.trim(),
    })
    .select('*')
    .single()
  if (error) {
    toast.error(error.message)
    return
  }
  comments.value = [...comments.value, data as VideoComment]
  newCommentBody.value = ''
  toast.success('댓글 등록')
}

async function removeComment(id: string) {
  const sb = requireSupabase()
  const { error } = await sb.from('video_comments').delete().eq('id', id)
  if (error) {
    toast.error(error.message)
    return
  }
  comments.value = comments.value.filter((c) => c.id !== id)
}
</script>

<template>
  <div class="mx-auto max-w-4xl space-y-8 px-4 py-8">
    <div v-if="loading" class="space-y-4">
      <Skeleton class="aspect-video w-full rounded-lg" />
      <Skeleton class="h-10 w-2/3" />
    </div>
    <p v-else-if="err" class="text-destructive">{{ err }}</p>
    <template v-else-if="video">
      <div class="space-y-2">
        <div class="flex flex-wrap gap-2">
          <Badge
            v-for="gg in video.genres ?? []"
            :key="gg"
            variant="secondary"
            :class="{
              'blur-sm select-none': isGenreNameBlurred(gg, catalogGenres, profile, isAdmin()),
            }"
          >
            {{ gg }}
          </Badge>
          <Badge v-if="video.difficulty != null" variant="outline">Lv{{ video.difficulty }}</Badge>
          <Badge variant="outline">{{ video.topic }}</Badge>
        </div>
        <h1 class="text-2xl font-bold tracking-tight">{{ video.title }}</h1>
        <p v-if="video.description" class="text-muted-foreground">{{ video.description }}</p>
        <p v-if="sourceLinkHref" class="text-sm">
          <a
            :href="sourceLinkHref"
            target="_blank"
            rel="noopener noreferrer"
            class="font-medium text-primary underline underline-offset-4 hover:no-underline"
            >원본 링크 열기</a
          >
        </p>
      </div>

      <PracticeVideoPlayer
        :video-url="videoUrl"
        :loading="mediaLoading"
        :error="mediaError"
        :playback-locked="playbackLocked"
      />

      <div class="flex flex-wrap items-center gap-2">
        <Button v-if="user" :variant="isFavorite ? 'default' : 'outline'" @click="toggleFavorite">
          {{ isFavorite ? '★ 찜됨' : '☆ 찜하기' }}
        </Button>
        <div class="flex items-center gap-1 rounded-md border border-border bg-background px-1 py-0.5">
          <Button
            variant="ghost"
            size="sm"
            class="h-9 gap-1 px-2"
            :class="myReaction === 'like' ? 'bg-primary/15 text-primary' : ''"
            @click="setReaction('like')"
          >
            <ThumbsUp class="size-4" />
            <span class="tabular-nums">{{ video.likes_count ?? 0 }}</span>
          </Button>
          <Button
            variant="ghost"
            size="sm"
            class="h-9 gap-1 px-2"
            :class="myReaction === 'dislike' ? 'bg-destructive/15 text-destructive' : ''"
            @click="setReaction('dislike')"
          >
            <ThumbsDown class="size-4" />
            <span class="tabular-nums">{{ video.dislikes_count ?? 0 }}</span>
          </Button>
        </div>
        <span v-if="!user" class="text-xs text-muted-foreground">좋아요·싫어요는 로그인 후 사용할 수 있습니다.</span>
      </div>

      <Card v-if="user">
        <CardHeader>
          <CardTitle class="text-lg">구간 마크</CardTitle>
        </CardHeader>
        <CardContent class="space-y-4">
          <div class="flex flex-col gap-3 sm:flex-row sm:items-end">
            <div class="space-y-2">
              <Label for="mt">시간(초)</Label>
              <Input id="mt" v-model.number="newMarkT" type="number" min="0" class="w-28" />
            </div>
            <div class="min-w-0 flex-1 space-y-2">
              <Label for="ml">라벨</Label>
              <Input id="ml" v-model="newMarkLabel" placeholder="예: 기본 스텝" />
            </div>
            <Button type="button" @click="addMark">추가</Button>
          </div>
          <ul v-if="marks.length" class="list-inside list-disc space-y-1 text-sm">
            <li v-for="m in marks" :key="m.id">
              {{ Math.floor(Number(m.t_seconds)) }}초 — {{ m.label }}
              <button
                type="button"
                class="ml-2 text-xs text-destructive underline"
                @click="removeMark(m.id)"
              >
                삭제
              </button>
            </li>
          </ul>
          <p v-else class="text-sm text-muted-foreground">마크가 없습니다.</p>
        </CardContent>
      </Card>

      <Card v-if="user">
        <CardHeader>
          <CardTitle class="text-lg">연습 메모</CardTitle>
        </CardHeader>
        <CardContent class="space-y-4">
          <div class="flex flex-col gap-3 sm:flex-row sm:items-end">
            <div class="space-y-2">
              <Label for="nt">시간(초)</Label>
              <Input id="nt" v-model.number="newNoteT" type="number" min="0" class="w-28" placeholder="선택" />
            </div>
            <div class="min-w-0 flex-1 space-y-2">
              <Label for="nb">내용</Label>
              <Textarea id="nb" v-model="newNoteBody" rows="3" placeholder="개인 메모…" />
            </div>
            <Button type="button" @click="addNote">저장</Button>
          </div>
          <div v-for="n in notes" :key="n.id" class="rounded-md border p-3 text-sm">
            <div class="mb-1 flex justify-between text-muted-foreground">
              <span v-if="n.t_seconds != null">{{ Math.floor(Number(n.t_seconds)) }}초</span>
              <button type="button" class="text-destructive underline" @click="removeNote(n.id)">삭제</button>
            </div>
            <div class="whitespace-pre-wrap">{{ n.body }}</div>
          </div>
        </CardContent>
      </Card>

      <div>
        <h2 class="mb-3 text-lg font-semibold">댓글</h2>
        <div v-if="user" class="mb-4 space-y-2">
          <Textarea v-model="newCommentBody" rows="2" placeholder="댓글 작성" />
          <Button type="button" size="sm" @click="addComment">등록</Button>
        </div>
        <p v-else class="mb-4 text-sm text-muted-foreground">로그인 후 댓글을 작성할 수 있습니다.</p>
        <div class="space-y-3">
          <template v-for="c in comments" :key="c.id">
            <div class="rounded-md border bg-card/50 p-3 text-sm">
              <div class="flex flex-wrap items-center justify-between gap-2">
                <span class="font-medium">{{ c.author_display_name || '회원' }}</span>
                <span class="text-xs text-muted-foreground">{{
                  new Date(c.created_at).toLocaleString()
                }}</span>
              </div>
              <p class="mt-2 whitespace-pre-wrap">{{ c.body }}</p>
              <button
                v-if="user && c.user_id === user.id"
                type="button"
                class="mt-2 text-xs text-destructive underline"
                @click="removeComment(c.id)"
              >
                삭제
              </button>
            </div>
          </template>
        </div>
      </div>

      <Separator />
      <p v-if="!user" class="text-sm text-muted-foreground">
        로그인하면 찜·마크·메모·댓글 작성이 가능합니다.
      </p>
    </template>
  </div>
</template>
