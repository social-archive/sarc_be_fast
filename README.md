# Social Archive (`sarc_be_fast`)

Vue 3 · **shadcn-vue** · Tailwind · Supabase(Auth + Postgres + RLS) · **정적 미디어는 Vite `public/`** · 선택적 **Supabase Storage** · Vercel 배포.

바차타 등 **종목·난이도·태그**로 정리한 튜토리얼 카탈로그, **느린 재생·A–B 구간 반복**, 로그인 시 **찜·마크·메모·댓글·좋아요**, **태그별 유료 권한**(`membership_tag_grants`에 **어떤 태그를 샀는지** 이름 단위로 저장)을 지원합니다. 예: **`a1` 태그만 구매**한 사람은 `a1`이 붙은 영상만 풀 열람, **`a3`만 구매**한 사람은 `a3` 영상만 — 서로 다른 상품으로 취급합니다.

**진입 UX**: **홈(`/`)이 곧 동작 카탈로그**로 이어진다(`/` → `/videos`). 앱은 **첫 방문 시 로그인 화면으로 보내지 않는다**. 비회원도 목록·필터·상세(메타)·댓글 읽기 등을 하고, 찜·댓글 작성 등만 로그인·권한에 따른다.

## 제품 플랜 (Product plan)

**요약**: 바차타(확장 시 다른 종목) 튜토리얼 카탈로그를 Vue 3 반응형 웹으로 제공한다. UI는 shadcn-vue, **영상은 기본적으로 Git에 포함하는 `frontend/public/` 경로**(`videos/...` 등; 관리자 화면에서 DB에 상대 경로만 등록)와 **선택적 Supabase Storage**로 단일 카탈로그에 연결한다. 데이터·인증은 Supabase, 호스팅은 Vercel. **결제는 MVP에서 제외**하고, 멤버십은 DB(`profiles.membership_active_until`, `membership_tag_grants` 등)와 **관리자/SQL 수동 부여**로만 모델링한다. 서버 **ffmpeg 변환은 포함하지 않음**(로컬에서 WebM 등으로 준비 후 `public/`에 두거나 Storage에 올림).

### 비즈니스 목표

- **핵심 가치**: 동작을 **종목·난이도·카테고리·태그**로 정리한 튜토리얼 허브에서, **느리게 보기·구간 반복** 등 연습용 재생 UX를 제공한다.
- **UX 벤치마크(참고)**: [bachatasteps.com](https://bachatasteps.com/) — 난이도·카테고리·검색·컬렉션 개념 등. **미디어는 `public/` 정적 파일 또는 Storage**로 단일 카탈로그에 연결한다.
- **확장**: 스키마·UI의 **종목(topic)** 키를 기준으로 살사·키존바 등 토픽 전환을 확장할 수 있다.

### 확정 기술 스택

1. **프론트**: Vue 3 반응형 웹, [shadcn-vue](https://www.shadcn-vue.com/) + **Tailwind CSS**
2. **백엔드·인증**: **Supabase**(Auth + Postgres + RLS)
3. **영상·이미지**: 기본 **Vite `public/`**(빌드에 포함)·선택 **Supabase Storage** `video-assets`(서명 URL); 멤버 전용은 RLS(및 Storage 사용 시 서명 URL 정책)
4. **배포**: **Vercel**(`dist`, SPA rewrites)
5. **결제**: MVP **미포함**. 멤버십은 자격 플래그/만료일로 표현

### 제품 기능(역할별)

| 대상 | 기능 |
|------|------|
| 비회원 | 공개 카탈로그(목록·필터·검색·상세); **댓글 읽기**; 멤버십/태그 정책에 따라 태그 블러·재생 제한. **찜·좋아요/싫어요·댓글 작성·마크/메모는 불가** |
| 로그인(소셜 포함) | **찜**, **좋아요/싫어요**(`user_id`당 영상별 1건), **댓글 작성**, 연습 **마크/메모** — 모두 **로그인·세션(`auth.uid()`)** 필요(RLS로 비회원 쓰기 차단) |
| 유료 태그 구매자 | **`membership_active_until` 유효** + 영상에 붙은 **유료 태그마다** 그 이름이 `membership_tag_grants`에 있을 때만 재생·찜 등(서버 `user_can_access_video`와 동일). 관리자 예외 |

- **댓글**: `video_id` 단위, RLS·작성자 표시(`author_display_name` 등). **열람**은 공개 영상이면 비회원도 가능, **작성·삭제(본인)** 는 로그인 필요.
- **태그별 열람(핵심)**: `video_genres`에서 **멤버십 필요**인 태그는 “상품 SKU”처럼 취급합니다. 영상 `genres`에 `a1`만 있으면 사용자 `membership_tag_grants`에 **`'a1'`** 이 있어야 하고, `a3`만 있으면 **`'a3'`** 가 있어야 합니다. **한 영상에 `a1`과 `a3`가 둘 다 붙어 있으면** 두 태그를 **모두** 샀다고 보려면 grants에 **`a1`, `a3`가 같이** 있어야 합니다(번들 판매 시 SQL/관리에서 배열에 둘 다 넣으면 됨).
- **영상만 잠금**: `videos.requires_membership`만 켜고 유료 태그는 없으면 — **활성 멤버십**만 있으면 열람(태그 grant 불필요).

### 목표 아키텍처

```mermaid
flowchart LR
  User[Browser Vue shadcn]
  Supabase[(Supabase Auth DB Storage)]
  User --> Supabase
```

- **선택**: 멤버 전용 **서명 URL**이 필요하면 Vercel Serverless 또는 Supabase Edge에 최소 API만 둔다.

### 저장소 구조

| 경로 | 역할 |
|------|------|
| `frontend/` | Vue 3 + Vite + TS + Tailwind + shadcn-vue |
| `video-cli/` | **별도** 로컬 CLI — ffmpeg로 WebM(VP9) 인코딩 → `frontend/public/videos/` 등에 출력 |
| `supabase/migrations/` | 스키마·RLS |
| `api/` | (선택) 변환·서명 전용 API |

### 구현 로드맵(플랜 단계)

| 단계 | 내용 |
|------|------|
| 1 | 프론트 스캐폴딩 + shadcn-vue 디자인 시스템 |
| 2 | Supabase 스키마·RLS(영상·댓글·멤버십·태그 잠금) |
| 3 | Storage·`public/` 재생 + 연습 UX(배속·A–B 루프), 관리자 등록 |
| 4 | 소셜 로그인·찜·댓글 |
| 5 | 멤버십(태그·영상 단위) |
| 6 | Vercel 빌드·SPA 폴백 |
| 7 | 문서(환경 변수·OAuth·확장 포인트) |

### 리스크·주의

- **`public/`**: 정적 파일은 배포 시점에 빌드에 포함됨(런타임 업로드 없음).  
- **Storage**: Supabase 대역·용량에 따름
- **멤버십**: 관리자 권한은 `role = admin` RLS로 제한
- **댓글**: MVP 범위를 넘기지 않도록 유지(모더레이션·퀴즈 등은 후순위)

---

## 로컬 개발

1. **Supabase**에서 DB를 새로 쓸 거면 **Project Settings → Database**에서 리셋하거나 빈 프로젝트를 쓰고, SQL Editor에서 [`supabase/migrations/001_initial_schema.sql`](supabase/migrations/001_initial_schema.sql) **한 파일만** 실행합니다. (`video_topics`, `video_genres`(태그별 멤버십), 좋아요/싫어요, `source_url`, Storage·public 경로 영상 등 전부 포함. Cloudinary 없음.) Storage 버킷·정책은 대시보드에서 별도 구성합니다.
2. **Authentication → Providers → Google**에서 로그인을 켜고, 아래 **[Google 로그인 켜기](#google-로그인-켜기)**를 따릅니다.  
   이 앱은 OAuth 후 **`{사이트 origin}/auth/callback`**(예: `http://localhost:5173/auth/callback`)으로 돌아옵니다. Supabase **URL Configuration → Redirect URLs**에 로컬·프로덕션 주소를 모두 넣어 두세요.
3. **첫 관리자 지정** (SQL Editor). 이메일로 지정할 때:

   ```sql
   update public.profiles
   set role = 'admin'
   where user_id = (
     select id from auth.users where lower(email) = lower('your@email.com')
   );
   ```

   한 행이 갱신되지 않으면 그 이메일로 **한 번이라도 가입·로그인**해 `profiles` 행이 생겼는지 확인합니다. UUID를 이미 알면 기존처럼 `where user_id = '…'` 도 됩니다.

4. **멤버십(수동)** 예시 — 기한 + **열람 가능한 태그**(카탈로그 이름과 동일):

   ```sql
   update public.profiles
   set
     membership_active_until = now() + interval '1 year',
     membership_tag_grants = array['Spin', 'Footwork']::text[]
   where user_id = 'YOUR_AUTH_USER_UUID';
   ```

   「멤버십 필요」태그가 영상에 여러 개 붙어 있으면 **모두** `membership_tag_grants`에 포함돼 있어야 열람됩니다.

5. 프론트 설정:

   ```bash
   cd frontend
   cp .env.example .env.local
   # 필수: VITE_SUPABASE_URL, VITE_SUPABASE_ANON_KEY 또는 PUBLISHABLE_KEY
   npm install
   npm run dev
   ```

6. **관리자**로 로그인한 뒤 변환한 **WebM**(또는 MP4)을 `frontend/public/videos/`에 두고(Git 커밋·배포에 포함), **관리 → 태그 관리**에서 태그를 추가한 뒤 필요 시 **멤버십 필요**를 켭니다. **public 영상**에서 `videos/파일명.webm` 형태로 등록합니다.  
   **인코딩은 웹 앱 밖에서** [`video-cli/`](video-cli/README.md) 로 실행합니다. 기본이 **720p·가성비 플랜**이므로 예: `cd video-cli && node src/cli.mjs ../raw/lesson.mp4 -o ../frontend/public/videos/lesson.webm`

### Google 로그인 켜기

프론트 코드는 이미 `signInWithOAuth({ provider: 'google' })`와 `redirectTo: {origin}/auth/callback`을 사용합니다. **Client Secret은 Supabase 대시보드에만** 붙여 넣고 Git·`.env`에는 넣지 마세요.

1. **Supabase** → *Authentication* → *Providers* → **Google** → **Enable Sign in with Google**.
2. 같은 화면에 표시되는 **Callback URL (for OAuth)**를 복사합니다. 형식은 `https://<PROJECT_REF>.supabase.co/auth/v1/callback` 입니다.
3. **[Google Cloud Console](https://console.cloud.google.com/)** → *APIs & Services* → *Credentials* → **Create Credentials** → **OAuth client ID** → 유형 **Web application**.
   - **Authorized JavaScript origins**: `http://localhost:5173`, 배포 도메인 `https://your-domain.com` (Vercel 실제 URL 포함).
   - **Authorized redirect URIs**: **2번에서 복사한 Supabase Callback URL만** 추가합니다.  
     (Vue 앱의 `/auth/callback`은 여기 넣지 않습니다. Google은 Supabase로만 돌려보냅니다.)
4. 생성된 **Client ID**와 **Client Secret**을 Supabase Google 제공자 화면에 그대로 붙여 넣고 저장합니다.
5. **Supabase** → *Authentication* → **URL Configuration**  
   - **Site URL**: 로컬 개발이면 `http://localhost:5173`, 프로덕션이면 실제 사이트 URL.  
   - **Redirect URLs**에 다음을 추가합니다 (필요한 만큼):  
     `http://localhost:5173/auth/callback`  
     `https://your-domain.com/auth/callback`
6. **Skip nonce checks**·**Allow users without an email**은 기본값(끔)을 권장합니다. 특수한 네이티브/iOS 연동이 없으면 nonce 검증을 끄지 않는 것이 안전합니다.

이후 로그인/회원가입 화면의 Google 버튼으로 동작을 확인합니다.

### Supabase OAuth 2.1 / OIDC 엔드포인트 (대시보드에 표시되는 주소)

다음은 **Supabase 자체가 OAuth 2.1 인증 서버로 동작할 때**, 다른 앱이 연동할 때 쓰는 공개 메타데이터입니다.

| 용도 | 경로(예: 프로젝트 `https://<PROJECT_REF>.supabase.co`) |
|------|----------------------------------------------------------|
| Authorization | `/auth/v1/oauth/authorize` |
| Token | `/auth/v1/oauth/token` |
| JWKS | `/auth/v1/.well-known/jwks.json` |
| OIDC discovery | `/auth/v1/.well-known/openid-configuration` |

**이 저장소의 Vue 앱 + Google 제공자 로그인**은 `@supabase/supabase-js`의 `signInWithOAuth`로 처리되며, 위 URL을 **Google Cloud 콘솔이나 `.env`에 넣을 필요는 없습니다.** Google 연동에 필요한 것은 **[Google 로그인 켜기](#google-로그인-켜기)**의 `…/auth/v1/callback`뿐입니다. 별도 서비스가 “Supabase Auth로 로그인”하는 B2B 연동을 만들 때만 위 엔드포인트를 참고하면 됩니다.

### Supabase URL이 `.env.local`과 다를 때 (`ERR_NAME_NOT_RESOLVED` 등)

Vite는 **dev 서버를 띄운 터미널의 환경 변수**에 이미 있는 `VITE_*` 값을 **`.env.local`보다 우선**합니다. 그래서 예전 프로젝트 ref(`msaeqz…` 등)가 셸에 남아 있으면, `.env.local`을 고쳐도 요청은 계속 잘못된 호스트로 나갑니다.

1. dev 서버를 띄운 터미널에서 확인: `echo $VITE_SUPABASE_URL`  
   - 값이 나오면: `unset VITE_SUPABASE_URL` (필요하면 `unset VITE_SUPABASE_PUBLISHABLE_KEY` 등도)  
   - `~/.zshrc` / `~/.profile`에 `export VITE_SUPABASE_URL=…` 가 남아 있지 않은지 확인합니다.
2. `cd frontend` 후 캐시 삭제: `rm -rf node_modules/.vite`
3. `npm run dev` 다시 실행 → 브라우저에서 사이트 데이터 삭제 또는 시크릿 창.
4. 개발 모드 콘솔에 찍히는 `[Supabase] VITE_SUPABASE_URL →`가 **현재 프로젝트 URL**과 같은지 확인합니다 (`frontend/src/utils/supabase.ts`).

## 멤버십·태그 잠금 (태그 단위 구매)

- **관리 → 태그 관리**에서 **멤버십 필요**인 태그(예: 상품명 `a1`, `a3`)는 “이 이름을 산 사람만 이 태그가 붙은 영상 풀 접근”으로 둡니다.
- DB: 사용자 **`membership_active_until`** 이 현재보다 미래이고, 영상에 붙은 **모든** 유료 태그 이름이 **`profiles.membership_tag_grants` text[]** 에 들어 있어야 `user_can_access_video`가 참(찜·반응·RLS에서 쓰는 쪽). 목록/메타는 별도 정책으로 비회원도 볼 수 있게 둘 수 있음.
- **예**: 영상 A는 `genres = {a1}`, 영상 B는 `genres = {a3}` → A는 grants에 `a1` 있는 계정만, B는 `a3` 있는 계정만. 영상 C가 `{a1,a3}`이면 grants에 **둘 다** 필요.
- **영상만 `requires_membership`**: 카탈로그 태그는 무료인데 영상 전체를 회원 전용으로 두려면 행 플래그만 켬 → 유효 멤버십만 있으면 됨(grants와 무관).

## Vercel

- 프로젝트 **Root Directory** 를 `frontend` 로 두고 빌드합니다 (`npm run build`, 출력 `dist`).
- [`frontend/vercel.json`](frontend/vercel.json) 에 SPA 폴백이 있습니다. **경로에 파일 확장자가 있는 요청**(예: `/videos/foo.webm`, `/favicon.svg`)은 HTML로 넘기지 않도록 해 두었으므로, `public/` 아래 정적 영상·이미지가 그대로 서빙됩니다.
- 환경 변수에 `VITE_*` 값을 동일하게 등록합니다.

## 보안

- `anon` / publishable 키만 프론트에 두고, 서비스 롤 키는 빌드/클라이언트에 넣지 마세요.
- 멤버 전용 영상은 RLS에서 `videos.requires_membership` · `video_genres.requires_membership`(태그) · `profiles.membership_active_until` · `profiles.membership_tag_grants` 로 판별합니다.
