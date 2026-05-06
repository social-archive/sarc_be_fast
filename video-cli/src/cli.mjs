#!/usr/bin/env node
/**
 * 프론트와 분리된 영상 처리 CLI. 시스템에 ffmpeg(libvpx-vp9, libopus) 필요.
 * 기본 = 플랜 가성비: 720p·30fps, -g 30, deadline good, cpu-used 2, Opus 64k, CRF 34.
 */
import { spawnSync } from 'node:child_process'
import { parseArgs } from 'node:util'
import { basename, dirname, extname, join, resolve } from 'node:path'
import { existsSync } from 'node:fs'

function printHelp() {
  console.log(`
sarc-video — WebM(VP9) 인코딩 (ffmpeg 호출)

기본 동작은 **웹 가성비 플랜**(720p·30fps, GOP 1초, CRF 34, Opus 64k)입니다.

사용법:
  sarc-video <입력파일> [옵션]
  npm run video -- <입력파일> [옵션]   (video-cli 디렉터리에서)

옵션:
  --fine-seek           GOP 짧게(-g 15, ~0.5s@30fps) — 시크·A–B 우선, 용량↑
  --raw                 해상도·fps 유지, VP9 최소 옵션만 (CRF 기본 32, Opus 96k)
  -o, --output <path>   출력 경로 (기본: 입력과 같은 폴더에 <이름>.webm)
  --no-audio            오디오 트랙 제거 (-an)
  --crf <n>             VP9 CRF (가성비 기본 34, --raw 기본 32)
  --dry-run             ffmpeg 명령만 출력, 실행 안 함
  -h, --help            도움말

예:
  sarc-video ./in.mp4 -o ../frontend/public/videos/out.webm
  sarc-video ./in.mp4 --fine-seek -o ../frontend/public/videos/out.webm
  sarc-video ./in.mp4 --raw -o ../frontend/public/videos/out.webm

요구: PATH에 ffmpeg (VP9·Opus 인코더 빌드)
`)
}

function ffmpegAvailable() {
  const r = spawnSync('ffmpeg', ['-hide_banner', '-version'], {
    encoding: 'utf8',
    stdio: ['ignore', 'pipe', 'pipe'],
  })
  return r.status === 0
}

/**
 * @param {'cost' | 'fine-seek' | 'raw'} mode
 */
function buildArgs({ inputPath, outputPath, crf, noAudio, mode }) {
  const args = ['-hide_banner', '-y', '-i', inputPath]

  let vf = ''
  let g = ''
  let tileColumns = ''
  let deadline = ''
  let cpuUsed = ''
  let audioBitrate = '64k'

  if (mode === 'raw') {
    audioBitrate = '96k'
  } else {
    vf = 'scale=-2:720,fps=30'
    g = mode === 'fine-seek' ? '15' : '30'
    tileColumns = '1'
    deadline = 'good'
    cpuUsed = '2'
  }

  if (vf) args.push('-vf', vf)
  if (noAudio) {
    args.push('-an')
  }

  args.push('-c:v', 'libvpx-vp9', '-crf', String(crf), '-b:v', '0', '-row-mt', '1')
  if (g) args.push('-g', g)
  if (tileColumns) args.push('-tile-columns', tileColumns)
  if (deadline) args.push('-deadline', deadline)
  if (cpuUsed) args.push('-cpu-used', cpuUsed)

  if (!noAudio) {
    args.push('-c:a', 'libopus', '-b:a', audioBitrate)
  }

  args.push(outputPath)
  return args
}

function main() {
  const { values, positionals } = parseArgs({
    args: process.argv.slice(2),
    options: {
      'fine-seek': { type: 'boolean', default: false },
      raw: { type: 'boolean', default: false },
      output: { type: 'string', short: 'o' },
      'no-audio': { type: 'boolean', default: false },
      crf: { type: 'string' },
      'dry-run': { type: 'boolean', default: false },
      help: { type: 'boolean', short: 'h', default: false },
    },
    allowPositionals: true,
    strict: true,
  })

  if (values.help) {
    printHelp()
    process.exit(0)
  }
  if (positionals.length === 0) {
    printHelp()
    process.exit(1)
  }

  if (values.raw && values['fine-seek']) {
    console.error('--raw 와 --fine-seek 은 함께 쓸 수 없습니다.')
    process.exit(1)
  }

  /** @type {'cost' | 'fine-seek' | 'raw'} */
  let mode = 'cost'
  if (values.raw) mode = 'raw'
  else if (values['fine-seek']) mode = 'fine-seek'

  const inputRaw = positionals[0]
  const inputPath = resolve(process.cwd(), inputRaw)

  if (!existsSync(inputPath)) {
    console.error(`입력 파일을 찾을 수 없습니다: ${inputPath}`)
    process.exit(1)
  }

  const base = basename(inputPath, extname(inputPath))
  const defaultOut = join(dirname(inputPath), `${base}.webm`)
  const outputPath = values.output ? resolve(process.cwd(), values.output) : defaultOut

  const defaultCrf = mode === 'raw' ? 32 : 34
  const crfRaw = values.crf ?? String(defaultCrf)
  const crf = Number.parseInt(crfRaw, 10)
  if (Number.isNaN(crf) || crf < 0 || crf > 63) {
    console.error('--crf 는 0~63 정수여야 합니다.')
    process.exit(1)
  }

  const noAudio = values['no-audio']
  const ffArgs = buildArgs({ inputPath, outputPath, crf, noAudio, mode })

  if (values['dry-run']) {
    console.log('ffmpeg', ffArgs.map((a) => (/\s/.test(a) ? JSON.stringify(a) : a)).join(' '))
    process.exit(0)
  }

  if (!ffmpegAvailable()) {
    console.error('ffmpeg 를 실행할 수 없습니다. 설치 후 PATH에 넣어 주세요.')
    process.exit(1)
  }

  const run = spawnSync('ffmpeg', ffArgs, { stdio: 'inherit' })
  if (run.status !== 0) {
    process.exit(run.status ?? 1)
  }
  console.error(`완료: ${outputPath}`)
}

main()
