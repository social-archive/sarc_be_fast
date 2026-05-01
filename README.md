# sarc_be_fast

Vue + Supabase 웹앱 **Social Archive** (`social-archive`).

**배포 순서:** 기능·스키마·백엔드·로컬 검증을 먼저 끝내고, **Vercel(프론트) 배포는 가장 마지막**에 진행합니다.

## 로컬 개발

`frontend` 디렉터리에서 실행합니다.

```bash
cd frontend && npm install && npm run dev
```

### `npm i` 시 `spawn sh ENOENT` / `esbuild` 관련 오류가 날 때

1. `frontend`에서 깨끗이 다시 설치합니다.

   ```bash
   cd frontend
   rm -rf node_modules package-lock.json
   npm cache clean --force
   npm install
   ```

2. 그래도 같으면 **`/bin/sh` 존재 확인**: `ls /bin/sh` (있어야 함).

3. Apple Silicon에서 **Rosetta용 x64 Node**만 깔린 경우 바이너리가 어긋날 수 있어, 공식 로컬 패키지에 맞게 Node를 다시 설치해 보세요.

`package.json`에 `esbuild`를 직접 넣어 두었으므로, 위 클린 설치 후 대부분 해결되는 경우가 많습니다.

## 프론트 Supabase 설정

1. `frontend`에서 `npm install` (위 명령에 포함됨).

2. `frontend/.env.local`에 다음을 두면 됩니다(저장소에 커밋하지 마세요).

   - `VITE_SUPABASE_URL`
   - `VITE_SUPABASE_PUBLISHABLE_KEY` — Dashboard의 Publishable key(`sb_publishable_…`)

   레거시 anon JWT만 있을 경우 `VITE_SUPABASE_ANON_KEY`도 지원합니다.

3. DB는 [`supabase/migrations/001_initial_schema.sql`](supabase/migrations/001_initial_schema.sql)을 SQL Editor 등에서 실행합니다. 과거 **`genre`(단일)** 만 썼다면 이어서 [`002_video_genres_array.sql`](supabase/migrations/002_video_genres_array.sql)도 실행하면 **`genres`(배열)** 로 옮길 수 있습니다.

4. 클라이언트는 [`frontend/src/utils/supabase.ts`](frontend/src/utils/supabase.ts)에서 `createClient`를 내보냅니다.

## 보안

공개 채널에 API 키를 붙여 넣었다면 Supabase Dashboard에서 키를 회전하는 것을 권장합니다. `.env.local`은 `.gitignore`에 포함되어 있습니다.

## 브랜드

앱 이름은 **Social Archive** (`social-archive`). 실제 사용자에게 가는 **인증 메일 템플릿**(제목·본문)은 Supabase **Authentication → Email Templates**에서 수정하면 됩니다.

## Vercel 배포 (최종 단계)

맨 나중에 할 일:

1. Vercel에 Git 연동 후 **Root Directory**를 `frontend`로 지정(또는 모노레포 설정에 맞게 루트 선택).
2. Build: `npm run build`, Output: `dist`.
3. 환경 변수에 `VITE_SUPABASE_URL`, `VITE_SUPABASE_PUBLISHABLE_KEY`(또는 anon) 등록.
4. Open Graph·크롤러 분기는 동일 도메인·프록시 설계가 필요하면 별도로 정리 후 연결.
