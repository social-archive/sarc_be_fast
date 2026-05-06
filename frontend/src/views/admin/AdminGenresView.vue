<script setup lang="ts">
import { onMounted, ref } from 'vue'
import { RouterLink } from 'vue-router'
import { toast } from 'vue-sonner'
import { requireSupabase } from '@/utils/supabase'
import { fetchVideoGenres } from '@/utils/videoGenres'
import type { VideoGenre } from '@/types/db'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Switch } from '@/components/ui/switch'

const catalog = ref<VideoGenre[]>([])
const loading = ref(true)
const busy = ref(false)
const newName = ref('')

async function reload() {
  const sb = requireSupabase()
  catalog.value = await fetchVideoGenres(sb)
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

async function addGenre() {
  const name = newName.value.trim()
  if (!name) {
    toast.error('태그 이름을 입력하세요.')
    return
  }
  const sb = requireSupabase()
  busy.value = true
  try {
    const nextOrder =
      catalog.value.length === 0 ? 0 : Math.max(...catalog.value.map((g) => g.sort_order), -1) + 1
    const { error } = await sb.from('video_genres').insert({ name, sort_order: nextOrder, requires_membership: false })
    if (error) throw error
    newName.value = ''
    toast.success('태그가 추가되었습니다.')
    await reload()
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '추가 실패')
  } finally {
    busy.value = false
  }
}

async function setGenreMembership(row: VideoGenre, requires_membership: boolean) {
  const sb = requireSupabase()
  busy.value = true
  try {
    const { error } = await sb.from('video_genres').update({ requires_membership }).eq('name', row.name)
    if (error) throw error
    await reload()
    toast.success(requires_membership ? '멤버십 전용 태그로 설정했습니다.' : '누구나 열람 가능한 태그로 바꿨습니다.')
  } catch (e: unknown) {
    toast.error(e instanceof Error ? e.message : '저장 실패')
  } finally {
    busy.value = false
  }
}

async function removeGenre(row: VideoGenre) {
  if (!confirm(`태그 "${row.name}" 을(를) 삭제할까요? (사용 중인 영상이 있으면 삭제되지 않습니다.)`)) return
  const sb = requireSupabase()
  busy.value = true
  try {
    const { error } = await sb.from('video_genres').delete().eq('name', row.name)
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
      「멤버십 필요」태그가 붙은 영상은 <strong>활성 멤버십</strong>이 있고, 사용자 프로필의
    <code class="rounded bg-muted px-1">membership_tag_grants</code>에 그 태그 이름이 모두 포함될 때만 열람됩니다(관리자 제외).
    </p>

    <Card>
      <CardHeader>
        <CardTitle>태그 추가</CardTitle>
        <CardDescription>이름은 저장 후 바꾸려면 삭제 후 다시 추가해야 합니다.</CardDescription>
      </CardHeader>
      <CardContent class="flex flex-col gap-4 sm:flex-row sm:items-end">
        <div class="flex-1 space-y-2">
          <Label for="gn">새 태그 이름</Label>
          <Input id="gn" v-model="newName" placeholder="예: Spin" autocapitalize="off" @keydown.enter.prevent="addGenre" />
        </div>
        <Button type="button" :disabled="busy || loading" @click="addGenre">추가</Button>
      </CardContent>
    </Card>

    <Card>
      <CardHeader>
        <CardTitle>등록된 태그</CardTitle>
      </CardHeader>
      <CardContent>
        <p v-if="loading" class="text-sm text-muted-foreground">불러오는 중…</p>
        <ul v-else class="divide-y rounded-md border">
          <li
            v-for="g in catalog"
            :key="g.name"
            class="flex flex-col gap-3 px-4 py-3 text-sm sm:flex-row sm:items-center sm:justify-between"
          >
            <span class="font-medium">{{ g.name }}</span>
            <div class="flex flex-wrap items-center gap-4">
              <div class="flex items-center gap-2">
                <Switch
                  :id="'mem-' + g.name"
                  :checked="g.requires_membership"
                  :disabled="busy"
                  @update:checked="
                    (v: boolean | 'indeterminate') => v !== 'indeterminate' && setGenreMembership(g, v)
                  "
                />
                <Label :for="'mem-' + g.name" class="cursor-pointer font-normal text-muted-foreground">
                  멤버십 필요
                </Label>
              </div>
              <Button type="button" variant="outline" size="sm" :disabled="busy" @click="removeGenre(g)">
                삭제
              </Button>
            </div>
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
