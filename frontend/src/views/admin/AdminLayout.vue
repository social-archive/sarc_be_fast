<script setup lang="ts">
import { RouterLink, RouterView } from 'vue-router'
</script>

<template>
  <div class="mx-auto max-w-4xl px-4 py-8">
    <nav class="mb-8 flex flex-wrap gap-4 border-b pb-4 text-sm font-medium">
      <RouterLink to="/admin" class="text-muted-foreground hover:text-foreground" active-class="!text-foreground">
        관리 홈
      </RouterLink>
      <RouterLink
        to="/admin/topics"
        class="text-muted-foreground hover:text-foreground"
        active-class="!text-foreground"
      >
        종목 관리
      </RouterLink>
      <RouterLink
        to="/admin/genres"
        class="text-muted-foreground hover:text-foreground"
        active-class="!text-foreground"
      >
        태그 관리
      </RouterLink>
      <RouterLink
        to="/admin/videos/public"
        class="text-muted-foreground hover:text-foreground"
        active-class="!text-foreground"
      >
        public 영상
      </RouterLink>
      <RouterLink to="/videos" class="ml-auto text-muted-foreground hover:text-foreground">← 사이트</RouterLink>
    </nav>
    <RouterView />
  </div>
</template>
