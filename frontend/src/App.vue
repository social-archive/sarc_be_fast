<script setup lang="ts">
import { RouterLink, RouterView } from "vue-router";
import { useAuth } from "@/composables/useAuth";

const { user, profile, signOut, isAdmin } = useAuth();

async function onLogout() {
  await signOut();
}
</script>

<template>
  <header
    style="
      border-bottom: 1px solid var(--border);
      background: var(--surface);
      position: sticky;
      top: 0;
      z-index: 20;
    "
  >
    <div
      class="row"
      style="max-width: 960px; margin: 0 auto; padding: 0.75rem 1.25rem; justify-content: space-between"
    >
      <div class="row" style="gap: 1rem">
        <RouterLink to="/videos" style="font-weight: 700; color: var(--text); text-decoration: none"
          >댄스 PWA</RouterLink
        >
        <nav class="row" style="gap: 0.75rem">
          <RouterLink to="/videos">목록</RouterLink>
          <RouterLink v-if="user" :to="{ name: 'videos', query: { favorites: '1' } }">찜</RouterLink>
          <RouterLink v-if="isAdmin()" to="/admin">관리</RouterLink>
        </nav>
      </div>
      <div class="row" style="gap: 0.5rem">
        <span v-if="user" class="muted" style="font-size: 0.85rem">{{
          profile?.display_name || user.email
        }}</span>
        <RouterLink v-if="!user" to="/login">로그인</RouterLink>
        <RouterLink v-if="!user" to="/register">가입</RouterLink>
        <button v-if="user" type="button" @click="onLogout">로그아웃</button>
      </div>
    </div>
  </header>
  <RouterView />
</template>
