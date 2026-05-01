import { createRouter, createWebHistory } from "vue-router";
import { useAuth } from "@/composables/useAuth";

const router = createRouter({
  history: createWebHistory(),
  routes: [
    { path: "/", redirect: "/videos" },
    {
      path: "/auth/callback",
      name: "auth-callback",
      component: () => import("@/views/AuthCallbackView.vue"),
      meta: { oauthCallback: true },
    },
    {
      path: "/login",
      name: "login",
      component: () => import("@/views/LoginView.vue"),
      meta: { guest: true },
    },
    {
      path: "/register",
      name: "register",
      component: () => import("@/views/RegisterView.vue"),
      meta: { guest: true },
    },
    {
      path: "/videos",
      name: "videos",
      component: () => import("@/views/VideoListView.vue"),
    },
    {
      path: "/v/:id",
      name: "video-detail",
      component: () => import("@/views/VideoDetailView.vue"),
      meta: { requiresAuth: true },
    },
    {
      path: "/admin",
      name: "admin",
      component: () => import("@/views/admin/AdminHome.vue"),
      meta: { requiresAuth: true, requiresAdmin: true },
    },
    {
      path: "/admin/videos/new",
      name: "admin-video-new",
      component: () => import("@/views/admin/AdminVideoNew.vue"),
      meta: { requiresAuth: true, requiresAdmin: true },
    },
  ],
});

router.beforeEach(async (to) => {
  const { ensureInit, user, profile } = useAuth();
  if (to.meta.oauthCallback) {
    try {
      await ensureInit();
    } catch {
      return { name: "login" };
    }
    return true;
  }
  try {
    await ensureInit();
  } catch {
    if (to.path !== "/login" && !to.meta.guest)
      return { name: "login", query: { redirect: to.fullPath } };
    return true;
  }
  if (to.meta.guest && user.value) return { path: "/videos" };
  if (to.meta.requiresAuth && !user.value) {
    return { name: "login", query: { redirect: to.fullPath } };
  }
  if (to.meta.requiresAdmin && profile.value?.role !== "admin") {
    return { path: "/videos" };
  }
  return true;
});

export default router;
