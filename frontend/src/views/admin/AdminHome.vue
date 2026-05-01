<script setup lang="ts">
import { RouterLink } from "vue-router";
</script>

<template>
  <main class="page">
    <h1>관리</h1>
    <p class="muted">카탈로그에 YouTube 영상을 등록합니다.</p>
    <div class="stack" style="max-width: 400px">
      <RouterLink to="/admin/videos/new" class="card" style="display: block; font-weight: 600">
        새 영상 등록
      </RouterLink>
      <RouterLink to="/videos" class="muted">← 목록으로</RouterLink>
    </div>
  </main>
</template>
