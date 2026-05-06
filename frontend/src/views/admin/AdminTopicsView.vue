<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import { toast } from 'vue-sonner'
import { requireSupabase } from '@/utils/supabase'
import { fetchVideoTopics } from '@/utils/videoTopics'
import type { VideoTopic } from '@/types/db'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'

const catalog = ref<VideoTopic[]>([])
const loading = ref(true)
const busy = ref(false)
const newName = ref('')

async function reload() {
  const sb = requireSupabase()
  catalog.value = await fetchVideoTopics(sb)
}

onMounted(async () => {
  loading.value = true
  try {
    await reload()
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '목록을 불러오지 못했습니다.')
  } finally {
    loading.value = false
  }
})

async function addTopic() {
  const name = newName.value.trim().toLowerCase().replace(/\s+/g, '_')
  if (!name) {
    toast.error('종목 이름을 입력하세요.')
    return
  }
  const sb = requireSupabase()
  busy.value = true
  try {
    const nextOrder =
      catalog.value.length === 0 ? 0 : Math.max(...catalog.value.map((t) => t.sort_order), -1) + 1
    const { error } = await sb.from('video_topics').insert({ name, sort_order: nextOrder })
    if (error) throw error
    newName.value = ''
    toast.success('종목이 추가되었습니다.')
    await reload()
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '추가 실패')
  } finally {
    busy.value = false
  }
}

async function removeTopic(row: VideoTopic) {
  if (!confirm(`종목 "${row.name}" 을(를) 삭제할까요? (영상에서 쓰 중이면 삭제되지 않습니다.)`)) return
  const sb = requireSupabase()
  busy.value = true
  try {
    const { error } = await sb.from('video_topics').delete().eq('name', row.name)
    if (error) throw error
    toast.success('삭제되었습니다.')
    await reload()
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '삭제 실패')
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <p class="text-sm text-muted-foreground">
      처음에는 <strong>bachata</strong>만 있습니다. 영문·소문자·밑줄을 권장합니다 (표시는 첫 글자만 대문자로 보입니다).
    </p>

    <Card>
      <CardHeader>
        <CardTitle>종목 추가</CardTitle>
        <CardDescription>저장 시 소문자·공백은 밑줄로 바꿉니다. 이름은 삭제 후 다시 추가해야 합니다.</CardDescription>
      </CardHeader>
      <CardContent class="flex flex-col gap-4 sm:flex-row sm:items-end">
        <div class="flex-1 space-y-2">
          <Label for="tn">새 종목 이름</Label>
          <Input id="tn" v-model="newName" placeholder="예: salsa" autocapitalize="off" @keydown.enter.prevent="addTopic" />
        </div>
        <Button type="button" :disabled="busy || loading" @click="addTopic">추가</Button>
      </CardContent>
    </Card>

    <Card>
      <CardHeader>
        <CardTitle>등록된 종목</CardTitle>
      </CardHeader>
      <CardContent>
        <p v-if="loading" class="text-sm text-muted-foreground">불러오는 중…</p>
        <ul v-else class="divide-y rounded-md border">
          <li
            v-for="t in catalog"
            :key="t.name"
            class="flex items-center justify-between gap-4 px-4 py-3 text-sm"
          >
            <span class="font-medium">{{ t.name }}</span>
            <Button type="button" variant="outline" size="sm" :disabled="busy" @click="removeTopic(t)">삭제</Button>
          </li>
        </ul>
        <p v-if="!loading && !catalog.length" class="text-sm text-muted-foreground">항목이 없습니다.</p>
        <p class="mt-4 text-sm text-muted-foreground">
          영상 등록:
          <RouterLink to="/admin/videos/public" class="text-primary underline">public 영상</RouterLink>
        </p>
      </CardContent>
    </Card>
  </div>
</template>
