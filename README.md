# sarc_be_fast

Vue + Supabase 댄스 영상 PWA 모노레포.

## 프론트 Supabase 설정

1. `frontend`에서 의존성 설치:

   ```bash
   cd frontend && npm install
   ```

2. `frontend/.env.local`에 다음을 두면 됩니다(저장소에 커밋하지 마세요).

   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_PUBLISHABLE_KEY` — Dashboard의 Publishable key(`sb_publishable_…`)

   레거시 anon JWT만 있을 경우 `VITE_SUPABASE_ANON_KEY`도 지원합니다.

3. 클라이언트는 [`frontend/src/utils/supabase.ts`](frontend/src/utils/supabase.ts)에서 `createClient`를 내보냅니다.

## 보안

공개 채널에 API 키를 붙여 넣었다면 Supabase Dashboard에서 키를 회전하는 것을 권장합니다. `.env.local`은 `.gitignore`에 포함되어 있습니다.
