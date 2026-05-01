<script setup lang="ts">
import { ref } from "vue";
import { useRouter } from "vue-router";
import { useAuth } from "@/composables/useAuth";

const router = useRouter();
const { signUp } = useAuth();

const email = ref("");
const password = ref("");
const displayName = ref("");
const error = ref("");
const busy = ref(false);

async function submit() {
  error.value = "";
  busy.value = true;
  try {
    await signUp(email.value, password.value, displayName.value || undefined);
    await router.replace("/videos");
  } catch (e: unknown) {
    error.value = e instanceof Error ? e.message : "가입 실패";
  } finally {
    busy.value = false;
  }
}
</script>

<template>
  <main class="page card" style="max-width: 420px; margin-top: 2rem">
    <h1>회원가입</h1>
    <form class="stack" @submit.prevent="submit">
      <div>
        <label for="d">표시 이름 (선택)</label>
        <input id="d" v-model="displayName" type="text" autocomplete="nickname" />
      </div>
      <div>
        <label for="e">이메일</label>
        <input id="e" v-model="email" type="email" required autocomplete="username" />
      </div>
      <div>
        <label for="p">비밀번호</label>
        <input id="p" v-model="password" type="password" required minlength="6" autocomplete="new-password" />
      </div>
      <p v-if="error" class="error">{{ error }}</p>
      <button class="primary" type="submit" :disabled="busy">가입</button>
    </form>
    <p class="muted" style="margin-top: 1rem">
      이미 계정이 있으면 <RouterLink to="/login">로그인</RouterLink>
    </p>
  </main>
</template>
