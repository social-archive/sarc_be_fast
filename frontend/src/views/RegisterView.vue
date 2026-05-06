<script setup lang="ts">
import { ref } from 'vue'
import { RouterLink, useRouter } from 'vue-router'
import { useAuth } from '@/composables/useAuth'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'

const router = useRouter()
const { signUp, signInWithGoogle } = useAuth()

const displayName = ref('')
const email = ref('')
const password = ref('')
const error = ref('')
const busy = ref(false)

async function onGoogle() {
  error.value = ''
  try {
    await signInWithGoogle('/videos')
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : 'Google 로그인 실패'
  }
}

async function submit() {
  error.value = ''
  busy.value = true
  try {
    await signUp(email.value.trim(), password.value, displayName.value.trim() || undefined)
    await router.replace('/videos')
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : '가입 실패'
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="mx-auto flex max-w-md flex-col gap-6 px-4 py-12">
    <Card>
      <CardHeader>
        <CardTitle>가입</CardTitle>
        <CardDescription>
          홈은 누구나 쓸 수 있는 동작 카탈로그입니다. 계정을 만들면 찜·댓글·연습 메모를 쓸 수 있습니다.
        </CardDescription>
      </CardHeader>
      <CardContent class="space-y-4">
        <Button variant="outline" class="w-full" type="button" @click="onGoogle">Google로 계속</Button>
        <div class="relative">
          <div class="absolute inset-0 flex items-center">
            <span class="w-full border-t" />
          </div>
          <div class="relative flex justify-center text-xs uppercase">
            <span class="bg-card px-2 text-muted-foreground">또는</span>
          </div>
        </div>
        <form class="space-y-4" @submit.prevent="submit">
          <div class="space-y-2">
            <Label for="dn">표시 이름</Label>
            <Input id="dn" v-model="displayName" type="text" autocomplete="nickname" />
          </div>
          <div class="space-y-2">
            <Label for="email">이메일</Label>
            <Input id="email" v-model="email" type="email" autocomplete="email" required />
          </div>
          <div class="space-y-2">
            <Label for="pw">비밀번호</Label>
            <Input id="pw" v-model="password" type="password" autocomplete="new-password" required />
          </div>
          <p v-if="error" class="text-sm text-destructive">{{ error }}</p>
          <Button type="submit" class="w-full" :disabled="busy">가입</Button>
        </form>
      </CardContent>
    </Card>
    <p class="text-center text-sm text-muted-foreground">
      이미 계정이 있으면
      <RouterLink to="/login" class="underline">로그인</RouterLink>
      ·
      <RouterLink to="/" class="underline">홈으로</RouterLink>
    </p>
  </div>
</template>
