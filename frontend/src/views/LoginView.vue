<script setup lang="ts">
import { ref } from "vue";
import { useRoute, useRouter } from "vue-router";
import { useAuth } from "@/composables/useAuth";
import { formatAuthError, normalizeEmail } from "@/lib/authErrors";

const route = useRoute();
const router = useRouter();
const { signIn } = useAuth();

const email = ref("");
const password = ref("");
const error = ref("");
const busy = ref(false);

async function submit() {
  error.value = "";
  const normalized = normalizeEmail(email.value);
  if (!normalized) {
    error.value = "이메일 주소를 입력해 주세요.";
    return;
  }
  busy.value = true;
  try {
    await signIn(normalized, password.value);
    const redir = (route.query.redirect as string) || "/videos";
    await router.replace(redir);
  } catch (e: unknown) {
    error.value = formatAuthError(e, "로그인에 실패했습니다.");
  } finally {
    busy.value = false;
  }
}
</script>

<template>
  <main class="page auth-sheet">
    <div class="auth-brand">
      <h1 class="auth-title">Social Archive</h1>
      <p class="auth-slug muted">social-archive</p>
    </div>
    <section class="card stack auth-card">
      <h2 class="auth-heading">로그인</h2>
      <p class="muted field-hint">가입 때 사용한 이메일과 비밀번호를 입력하세요.</p>
      <form class="stack" @submit.prevent="submit">
        <div>
          <label for="login-email">이메일 주소</label>
          <input
            id="login-email"
            v-model.trim="email"
            type="email"
            inputmode="email"
            autocomplete="username"
            spellcheck="false"
            maxlength="254"
            name="email"
            placeholder="예: 이름@예시.com"
            required
            autocapitalize="off"
          />
          <span class="field-hint muted">개인 또는 업무 계정 등 실제 받는 함이 있는 주소를 사용해 주세요.</span>
        </div>
        <div>
          <label for="login-password">비밀번호</label>
          <input
            id="login-password"
            v-model="password"
            type="password"
            autocomplete="current-password"
            required
            minlength="1"
          />
        </div>
        <p v-if="error" class="error" role="alert">{{ error }}</p>
        <button class="primary" type="submit" :disabled="busy">{{ busy ? "확인 중…" : "로그인" }}</button>
      </form>
      <p class="muted auth-footer">
        계정이 없으면 <RouterLink to="/register">회원가입</RouterLink>
      </p>
    </section>
  </main>
</template>
