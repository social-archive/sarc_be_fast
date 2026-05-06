<script setup lang="ts">
import type { VideoGenre } from '@/types/db'
import { Badge } from '@/components/ui/badge'
import { Checkbox } from '@/components/ui/checkbox'
import { Label } from '@/components/ui/label'

const props = defineProps<{
  genres: VideoGenre[]
  modelValue: string[]
}>()

const emit = defineEmits<{ 'update:modelValue': [value: string[]] }>()

function toggle(name: string, checked: boolean) {
  const s = new Set(props.modelValue)
  if (checked) s.add(name)
  else s.delete(name)
  emit('update:modelValue', [...s])
}
</script>

<template>
  <div class="flex flex-col gap-2">
    <p class="text-xs text-muted-foreground">체크를 여러 개 선택할 수 있습니다.</p>
    <div v-for="g in genres" :key="g.name" class="flex items-center gap-2">
      <Checkbox
        :id="`genre-${g.name}`"
        :checked="modelValue.includes(g.name)"
        @update:checked="(v: boolean | 'indeterminate') => toggle(g.name, v === true)"
      />
      <Label :for="`genre-${g.name}`" class="cursor-pointer font-normal">
        {{ g.name }}
        <Badge v-if="g.requires_membership" variant="secondary" class="ml-1 align-middle text-[10px]">멤버십</Badge>
      </Label>
    </div>
    <p v-if="!genres.length" class="text-sm text-muted-foreground">
      등록된 태그가 없습니다. <strong>관리자 → 태그 관리</strong>에서 추가하세요.
    </p>
  </div>
</template>
