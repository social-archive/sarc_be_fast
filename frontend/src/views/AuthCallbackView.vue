<script setup lang="ts">
import { onMounted, ref } from "vue";
import { useRouter } from "vue-router";
import { consumeOAuthReturnPath, useAuth } from "@/composables/useAuth";
import { requireSupabase } from "@/utils/supabase";

const router = useRouter();
const { refresh } = useAuth();

const err = ref("");
const busy = ref(true);

onMounted(async () => {
  err.value = "";
  busy.value = true;
  try {
    const sb = requireSupabase();
    const { error } = await sb.auth.exchangeCodeForSession(globalThis.location.href);
    if (error) {
      err.value = error.message;
      busy.value = false;
      return;
    }
    await refresh();
    await router.replace(consumeOAuthReturnPath());
  } catch (e: unknown) {
    err.value = e instanceof Error ? e.message : "로그인 처리에 실패했습니다.";
    busy.value = false;
  }
});
</script>

<template>
  <main class="page auth-sheet">
    <div class="auth-brand">
      <h1 class="auth-title">Social Archive</h1>
      <p class="auth-slug muted">social-archive</p>
    </div>
    <section class="card stack auth-card">
      <h2 class="auth-heading">로그인 연결 중</h2>
      <p v-if="busy && !err" class="muted">Google 계정으로 연결하는 중입니다…</p>
      <p v-if="err" class="error" role="alert">{{ err }}</p>
      <RouterLink v-if="err" to="/login">로그인 화면으로</RouterLink>
    </section>
  </main>
</template>
