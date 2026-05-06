<script setup lang="ts">
import { User } from 'lucide-vue-next'
import { RouterLink } from 'vue-router'
import { Button } from '@/components/ui/button'
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuLabel,
  DropdownMenuSeparator,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu'
import { useAuth } from '@/composables/useAuth'

const { user, profile, signOut, isAdmin, hasMembership } = useAuth()
</script>

<template>
  <header class="sticky top-0 z-50 border-b bg-background/95 backdrop-blur supports-[backdrop-filter]:bg-background/80">
    <div class="mx-auto flex h-14 max-w-5xl items-center justify-between gap-4 px-4">
      <div class="flex items-center gap-6">
        <RouterLink to="/" class="font-semibold tracking-tight text-foreground">
          Social Archive
        </RouterLink>
        <nav class="hidden items-center gap-3 text-sm sm:flex">
          <RouterLink
            to="/videos"
            class="text-muted-foreground hover:text-foreground"
            active-class="!text-foreground font-medium"
          >
            동작 카탈로그
          </RouterLink>
          <RouterLink
            v-if="user"
            :to="{ name: 'videos', query: { favorites: '1' } }"
            class="text-muted-foreground hover:text-foreground"
          >
            찜
          </RouterLink>
          <RouterLink
            v-if="isAdmin()"
            to="/admin"
            class="text-muted-foreground hover:text-foreground"
            active-class="!text-foreground font-medium"
          >
            관리
          </RouterLink>
        </nav>
      </div>
      <div class="flex items-center gap-2">
        <span
          v-if="user && hasMembership()"
          class="hidden text-xs font-medium text-primary sm:inline"
        >
          멤버십
        </span>
        <template v-if="!user">
          <Button variant="ghost" size="sm" as-child>
            <RouterLink to="/login">로그인</RouterLink>
          </Button>
          <Button size="sm" as-child>
            <RouterLink to="/register">가입</RouterLink>
          </Button>
        </template>
        <DropdownMenu v-else>
          <DropdownMenuTrigger as-child>
            <Button variant="outline" size="icon" class="relative">
              <User class="size-4" />
              <span class="sr-only">계정</span>
            </Button>
          </DropdownMenuTrigger>
          <DropdownMenuContent align="end" class="w-56">
            <DropdownMenuLabel class="font-normal">
              <div class="flex flex-col space-y-1">
                <p class="text-sm font-medium leading-none">
                  {{ profile?.display_name || user.email }}
                </p>
                <p class="text-xs leading-none text-muted-foreground">{{ user.email }}</p>
              </div>
            </DropdownMenuLabel>
            <DropdownMenuSeparator />
            <DropdownMenuItem class="sm:hidden" as-child>
              <RouterLink to="/videos">동작</RouterLink>
            </DropdownMenuItem>
            <DropdownMenuItem class="sm:hidden" as-child>
              <RouterLink :to="{ name: 'videos', query: { favorites: '1' } }">찜</RouterLink>
            </DropdownMenuItem>
            <DropdownMenuSeparator class="sm:hidden" />
            <DropdownMenuItem @click="signOut()">로그아웃</DropdownMenuItem>
          </DropdownMenuContent>
        </DropdownMenu>
      </div>
    </div>
  </header>
</template>
