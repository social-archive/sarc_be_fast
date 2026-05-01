/// <reference types="vite/client" />

interface ImportMetaEnv {
  readonly VITE_SUPABASE_URL: string;
  /** Dashboard Publishable API key (sb_publishable_…) */
  readonly VITE_SUPABASE_PUBLISHABLE_KEY?: string;
  /** 레거시 JWT anon key — PUBLISHABLE_KEY가 없을 때만 사용 */
  readonly VITE_SUPABASE_ANON_KEY?: string;
}

interface ImportMeta {
  readonly env: ImportMetaEnv;
}
