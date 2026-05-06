<script setup lang="ts">
import { ref } from 'vue'
import { RouterLink, useRoute, useRouter } from 'vue-router'
import { useAuth } from '@/composables/useAuth'
import { Button } from '@/components/ui/button'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'

const route = useRoute()
const router = useRouter()
const { signIn, signInWithGoogle } = useAuth()

const email = ref('')
const password = ref('')
const error = ref('')
const busy = ref(false)

function oauthReturnPath(): string {
  const r = route.query.redirect
  return typeof r === 'string' && r.startsWith('/') ? r : '/videos'
}

async function onGoogle() {
  error.value = ''
  try {
    await signInWithGoogle(oauthReturnPath())
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : 'Google 로그인 실패'
  }
}

async function submit() {
  error.value = ''
  busy.value = true
  try {
    await signIn(email.value.trim(), password.value)
    const redir = (route.query.redirect as string) || '/videos'
    await router.replace(redir)
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : '로그인 실패'
  } finally {
    busy.value = false
  }
}
</script>

<template>
  <div class="mx-auto flex max-w-md flex-col gap-6 px-4 py-12">
    <Card>
      <CardHeader>
        <CardTitle>로그인</CardTitle>
        <CardDescription>
          홈(/)은 동작 카탈로그입니다. 찜·댓글 등이 필요할 때만 로그인하면 됩니다.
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
            <Label for="email">이메일</Label>
            <Input id="email" v-model="email" type="email" autocomplete="email" required />
          </div>
          <div class="space-y-2">
            <Label for="pw">비밀번호</Label>
            <Input id="pw" v-model="password" type="password" autocomplete="current-password" required />
          </div>
          <p v-if="error" class="text-sm text-destructive">{{ error }}</p>
          <Button type="submit" class="w-full" :disabled="busy">로그인</Button>
        </form>
      </CardContent>
    </Card>
    <p class="text-center text-sm text-muted-foreground">
      계정이 없으면
      <RouterLink to="/register" class="underline">가입</RouterLink>
      ·
      <RouterLink to="/" class="underline">홈으로</RouterLink>
    </p>
  </div>
</template>
