# sarc-video-cli

웹 프론트(`frontend/`)와 **별도**로 두는 **로컬 영상 처리** 도구입니다. Node 18+ / **ffmpeg**(VP9·Opus)만 있으면 됩니다. 의존 npm 패키지 없음.

## 기본 동작 (가성비 플랜)

인자만 주면 **720p·30fps**, **GOP ~1초**(`-g 30`), **CRF 34**, **`deadline good`**, **`cpu-used 2`**, **Opus 64k** 로 인코딩합니다.

## 요구 사항

- [ffmpeg](https://ffmpeg.org/) — `libvpx-vp9`, `libopus` 가 포함된 빌드.

## 사용법

```bash
cd video-cli

# 기본(가성비) — 4분짜리면 수 분~십여 분 걸릴 수 있음
node src/cli.mjs por-que-te-niegas.mp4 -o ../frontend/public/videos/por-que-te-niegas.webm

# 시크·A–B 조금 더 우선 (GOP 짧음, 용량 ↑)
node src/cli.mjs ./in.mp4 --fine-seek -o ../frontend/public/videos/out.webm

# 원본 해상도 그대로(옛 동작에 가깝게)
node src/cli.mjs ./in.mp4 --raw -o ../frontend/public/videos/out.webm
```

### 옵션

| 옵션 | 설명 |
|------|------|
| `--fine-seek` | `-g 15` (~0.5s@30fps) |
| `--raw` | 스케일·fps·GOP·tile·deadline 생략, CRF 기본 32, Opus 96k |
| `-o, --output` | 출력 `.webm` |
| `--no-audio` | `-an` |
| `--crf` | 기본 가성비 34, `--raw` 시 32 |
| `--dry-run` | 명령만 출력 |
| `-h, --help` | 도움말 |

DB에는 `videos/파일명.webm` 형태로 등록하면 됩니다.
