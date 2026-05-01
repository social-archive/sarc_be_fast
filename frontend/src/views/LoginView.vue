<script setup lang="ts">
import { ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuth } from "@/composables/useAuth";

const route = useRoute();
const router = useRouter();
const { signIn } = useAuth();

const email = ref("");
const password = ref("");
const error = ref("");
const busy = ref(false);

async function submit() {
  error.value = "";
  busy.value = true;
  try {
    await signIn(email.value, password.value);
    const redir = (route.query.redirect as string) || "/videos";
    await router.replace(redir);
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : "로그인 실패";
  } finally {
    busy.value = false;
  }
}
</script>

<template>
  <main class="page card" style="max-width: 420px; margin-top: 2rem">
    <h1>로그인</h1>
    <form class="stack" @submit.prevent="submit">
      <div>
        <label for="e">이메일</label>
        <input id="e" v-model="email" type="email" required autocomplete="username" />
      </div>
      <div>
        <label for="p">비밀번호</label>
        <input id="p" v-model="password" type="password" required autocomplete="current-password" />
      </div>
      <p v-if="error" class="error">{{ error }}</p>
      <button class="primary" type="submit" :disabled="busy">로그인</button>
    </form>
    <p class="muted" style="margin-top: 1rem">
      계정이 없으면 <RouterLink to="/register">회원가입</RouterLink>
    </p>
  </main>
</template>
