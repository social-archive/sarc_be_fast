import type { User } from '@supabase/supabase-js'
import { ref, watch } from 'vue'
import { requireSupabase } from '@/utils/supabase'
import type { Profile } from '@/types/db'

const OAUTH_RETURN_KEY = 'sa_oauth_return_to'

export function consumeOAuthReturnPath(): string {
  const raw = sessionStorage.getItem(OAUTH_RETURN_KEY)
  sessionStorage.removeItem(OAUTH_RETURN_KEY)
  return raw && raw.startsWith('/') ? raw : '/videos'
}

const user = ref<User | null>(null)
const profile = ref<Profile | null>(null)
const loading = ref(true)
let initPromise: Promise<void> | null = null

async function loadProfile(uid: string) {
  const sb = requireSupabase()
  const { data, error } = await sb
    .from('profiles')
    .select('user_id, display_name, role, membership_active_until, membership_tag_grants')
    .eq('user_id', uid)
    .maybeSingle()
  if (error) throw error
  profile.value = {
    ...(data as Profile),
    membership_tag_grants: (data as { membership_tag_grants?: string[] } | null)?.membership_tag_grants ?? [],
  }
}

export function useAuth() {
  async function refresh() {
    const sb = requireSupabase()
    const { data } = await sb.auth.getSession()
    user.value = data.session?.user ?? null
    if (user.value) await loadProfile(user.value.id)
    else profile.value = null
  }

  function ensureInit(): Promise<void> {
    if (!initPromise) {
      const sb = requireSupabase()
      initPromise = (async () => {
        loading.value = true
        await refresh()
        loading.value = false
        sb.auth.onAuthStateChange(async (_event, session) => {
          user.value = session?.user ?? null
          if (user.value) await loadProfile(user.value.id)
          else profile.value = null
        })
      })()
    }
    return initPromise
  }

  watch(
    user,
    (u) => {
      if (!u) profile.value = null
    },
    { flush: 'sync' },
  )

  return {
    user,
    profile,
    loading,
    isAdmin: () => profile.value?.role === 'admin',
    hasMembership: () => {
      const until = profile.value?.membership_active_until
      if (!until) return false
      return new Date(until) > new Date()
    },
    ensureInit,
    refresh,
    async signIn(email: string, password: string) {
      const sb = requireSupabase()
      const { error } = await sb.auth.signInWithPassword({ email, password })
      if (error) throw error
      await refresh()
    },
    async signUp(email: string, password: string, displayName?: string) {
      const sb = requireSupabase()
      const { error } = await sb.auth.signUp({
        email,
        password,
        options: { data: { display_name: displayName ?? '' } },
      })
      if (error) throw error
      await refresh()
    },
    async signOut() {
      const sb = requireSupabase()
      await sb.auth.signOut()
      user.value = null
      profile.value = null
    },
    async signInWithGoogle(returnPath?: string) {
      const sb = requireSupabase()
      const path =
        returnPath && typeof returnPath === 'string' && returnPath.startsWith('/')
          ? returnPath
          : '/videos'
      sessionStorage.setItem(OAUTH_RETURN_KEY, path)
      const { error } = await sb.auth.signInWithOAuth({
        provider: 'google',
        options: {
          redirectTo: `${globalThis.location.origin}/auth/callback`,
        },
      })
      if (error) throw error
    },
  }
}
