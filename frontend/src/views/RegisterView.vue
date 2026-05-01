<script setup lang="ts">
import { ref } from "vue";
import { useRouter } from "vue-router";
import { useAuth } from "@/composables/useAuth";
import { formatAuthError, normalizeEmail } from "@/lib/authErrors";

const router = useRouter();
const { signUp } = useAuth();

const email = ref("");
const password = ref("");
const displayName = ref("");
const error = ref("");
const busy = ref(false);

async function submit() {
  error.value = "";
  const normalized = normalizeEmail(email.value);
  if (!normalized) {
    error.value = "이메일 주소를 입력해 주세요.";
    return;
  }
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(normalized)) {
    error.value = "이메일 형식으로 입력해 주세요. (예: 이름@예시.com)";
    return;
  }
  busy.value = true;
  try {
    await signUp(normalized, password.value, displayName.value.trim() || undefined);
    await router.replace("/videos");
  } catch (e: unknown) {
    error.value = formatAuthError(e, "가입에 실패했습니다.");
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
      <h2 class="auth-heading">회원가입</h2>
      <p class="muted field-hint">
        Supabase에서 이메일 확인을 쓰면, 가입 후 <strong style="font-weight: 600">인증 메일의 링크</strong>를 눌러야
        로그인할 수 있습니다.
      </p>
      <form class="stack" @submit.prevent="submit">
        <div>
          <label for="reg-display">표시 이름 <span class="muted">(선택)</span></label>
          <input
            id="reg-display"
            v-model="displayName"
            type="text"
            autocomplete="nickname"
            maxlength="80"
            placeholder="목록 상단 등에 표시됩니다."
          />
        </div>
        <div>
          <label for="reg-email">이메일 주소</label>
          <input
            id="reg-email"
            v-model.trim="email"
            type="email"
            inputmode="email"
            autocomplete="email"
            spellcheck="false"
            maxlength="254"
            name="email"
            placeholder="예: 이름@예시.com"
            required
            autocapitalize="off"
          />
          <span class="field-hint muted">로그인·비밀번호 찾기(설정 시)에 사용합니다. 타인에게 공개되지 않습니다.</span>
        </div>
        <div>
          <label for="reg-password">비밀번호</label>
          <input
            id="reg-password"
            v-model="password"
            type="password"
            required
            minlength="6"
            autocomplete="new-password"
            placeholder="6자 이상"
          />
        </div>
        <p v-if="error" class="error" role="alert">{{ error }}</p>
        <button class="primary" type="submit" :disabled="busy">{{ busy ? "처리 중…" : "가입하기" }}</button>
      </form>
      <p class="muted auth-footer">
        이미 계정이 있으면 <RouterLink to="/login">로그인</RouterLink>
      </p>
    </section>
  </main>
</template>
