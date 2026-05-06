<script setup lang="ts">
import { RouterLink } from 'vue-router'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
</script>

<template>
  <div class="space-y-6">
    <div>
      <h1 class="text-2xl font-bold tracking-tight">관리자</h1>
      <p class="text-sm text-muted-foreground">카탈로그와 태그·멤버십 정책을 구성합니다.</p>
    </div>
    <div class="grid gap-4 sm:grid-cols-2">
      <RouterLink to="/admin/topics">
        <Card class="h-full transition-shadow hover:shadow-md">
          <CardHeader>
            <CardTitle class="text-lg">종목 관리</CardTitle>
            <CardDescription
              >바차타 등 종목을 추가합니다. 영상의 종목은 여기 등록된 값만 사용할 수 있습니다.</CardDescription
            >
          </CardHeader>
          <CardContent class="text-sm text-primary">관리하기 →</CardContent>
        </Card>
      </RouterLink>
      <RouterLink to="/admin/genres">
        <Card class="h-full transition-shadow hover:shadow-md">
          <CardHeader>
            <CardTitle class="text-lg">태그 관리</CardTitle>
            <CardDescription
              >카탈로그에 태그를 추가합니다. 「멤버십 필요」태그가 붙은 영상은 <code class="rounded bg-muted px-1">membership_tag_grants</code>에 그 태그가 있어야 합니다.</CardDescription
            >
          </CardHeader>
          <CardContent class="text-sm text-primary">관리하기 →</CardContent>
        </Card>
      </RouterLink>
      <RouterLink to="/admin/videos/public">
        <Card class="h-full transition-shadow hover:shadow-md">
          <CardHeader>
            <CardTitle class="text-lg">public 폴더 영상</CardTitle>
            <CardDescription
              >Git의 <code class="rounded bg-muted px-1">public/videos/</code> 등에 파일을 두고, DB에 상대 경로만
              등록합니다.</CardDescription
            >
          </CardHeader>
          <CardContent class="text-sm text-primary">경로 등록 →</CardContent>
        </Card>
      </RouterLink>
    </div>
  </div>
</template>
