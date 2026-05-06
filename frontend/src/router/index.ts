import { createRouter, createWebHistory } from 'vue-router'
import { useAuth } from '@/composables/useAuth'

const router = createRouter({
  history: createWebHistory(),
  routes: [
    /** 홈 `/` → 카탈로그. 라우터는 비회원도 카탈로그 진입(초기화 실패 시에도 로그인으로 보내지 않음) */
    { path: '/', redirect: '/videos' },
    {
      path: '/auth/callback',
      name: 'auth-callback',
      component: () => import('@/views/AuthCallbackView.vue'),
      meta: { oauthCallback: true },
    },
    {
      path: '/login',
      name: 'login',
      component: () => import('@/views/LoginView.vue'),
      meta: { guest: true },
    },
    {
      path: '/register',
      name: 'register',
      component: () => import('@/views/RegisterView.vue'),
      meta: { guest: true },
    },
    {
      path: '/videos',
      name: 'videos',
      component: () => import('@/views/VideoListView.vue'),
    },
    {
      path: '/videos/:id',
      name: 'video-detail',
      component: () => import('@/views/VideoDetailView.vue'),
    },
    {
      path: '/admin',
      component: () => import('@/views/admin/AdminLayout.vue'),
      meta: { requiresAdmin: true },
      children: [
        { path: '', name: 'admin-home', component: () => import('@/views/admin/AdminHomeView.vue') },
        {
          path: 'topics',
          name: 'admin-topics',
          component: () => import('@/views/admin/AdminTopicsView.vue'),
        },
        {
          path: 'genres',
          name: 'admin-genres',
          component: () => import('@/views/admin/AdminGenresView.vue'),
        },
        {
          path: 'videos/public',
          name: 'admin-video-public',
          component: () => import('@/views/admin/AdminVideoPublicView.vue'),
        },
      ],
    },
  ],
})

router.beforeEach(async (to) => {
  const { ensureInit, user, profile } = useAuth()
  if (to.meta.oauthCallback) {
    try {
      await ensureInit()
    } catch {
      return { name: 'login' }
    }
    return true
  }
  try {
    await ensureInit()
  } catch {
    // 세션 초기화 실패(네트워크·환경 변수 등)여도 홈=카탈로그는 열람 가능해야 함. 로그인으로 리다이렉트하지 않음.
    return true
  }
  if (to.meta.guest && user.value) return { path: '/videos' }
  if (to.meta.requiresAdmin && profile.value?.role !== 'admin') {
    return { path: '/videos' }
  }
  return true
})

export default router
