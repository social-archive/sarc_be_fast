<script setup lang="ts">
import { onMounted } from 'vue'
import { useRouter } from 'vue-router'
import { consumeOAuthReturnPath, useAuth } from '@/composables/useAuth'

const router = useRouter()
const { refresh } = useAuth()

onMounted(async () => {
  try {
    const { requireSupabase } = await import('@/utils/supabase')
    const sb = requireSupabase()
    const url = new URL(window.location.href)
    const code = url.searchParams.get('code')
    if (code) {
      const { error } = await sb.auth.exchangeCodeForSession(code)
      if (error) throw error
    }
    await refresh()
    await router.replace(consumeOAuthReturnPath())
  } catch {
    await router.replace({ name: 'login' })
  }
})
</script>

<template>
  <div class="mx-auto max-w-md px-4 py-16 text-center text-sm text-muted-foreground">로그인 처리 중…</div>
</template>
