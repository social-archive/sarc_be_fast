<script setup lang="ts">
import { computed, ref, watch } from "vue";
import { useRoute } from "vue-router";
import { useAuth } from "@/composables/useAuth";
import { requireSupabase } from "@/utils/supabase";
import type { Video, VideoMark, VideoNote } from "@/types/database";

const route = useRoute();
const { user } = useAuth();

const videoIdRoute = computed(() => route.params.id as string);

const video = ref<Video | null>(null);
const marks = ref<VideoMark[]>([]);
const notes = ref<VideoNote[]>([]);
const isFavorite = ref(false);
const loading = ref(true);
const err = ref("");

const iframeStart = ref(0);
const iframeKey = ref(0);

const embedUrl = computed(() => {
  const v = video.value;
  if (!v) return "";
  let url = `https://www.youtube.com/embed/${encodeURIComponent(v.youtube_video_id)}?rel=0`;
  const s =
    iframeStart.value > 0
      ? iframeStart.value
      : typeof route.query.t === "string"
        ? parseFloat(route.query.t)
        : 0;
  if (Number.isFinite(s) && s > 0) url += `&start=${Math.floor(s)}`;
  return url;
});

const newMarkLabel = ref("");
const newMarkT = ref(0);
const newNoteBody = ref("");
const newNoteT = ref<number | null>(null);

function seekTo(sec: number) {
  iframeStart.value = Math.max(0, Math.floor(sec));
  iframeKey.value += 1;
}

async function loadAll() {
  const id = videoIdRoute.value;
  loading.value = true;
  err.value = "";
  const sb = requireSupabase();
  try {
    const { data: vrow, error: ve } = await sb.from("videos").select("*").eq("id", id).maybeSingle();
    if (ve) throw ve;
    if (!vrow) {
      video.value = null;
      err.value = "영상을 찾을 수 없습니다.";
      return;
    }
    video.value = vrow as Video;
    iframeStart.value = 0;
    iframeKey.value += 1;

    const uid = user.value?.id;
    if (!uid) {
      marks.value = [];
      notes.value = [];
      isFavorite.value = false;
      return;
    }

    const [mRes, nRes, fRes] = await Promise.all([
      sb.from("video_marks").select("*").eq("video_id", id).eq("user_id", uid).order("sort_order"),
      sb
        .from("video_notes")
        .select("*")
        .eq("video_id", id)
        .eq("user_id", uid)
        .order("created_at", { ascending: false }),
      sb.from("video_favorites").select("video_id").eq("video_id", id).eq("user_id", uid).maybeSingle(),
    ]);
    if (mRes.error) throw mRes.error;
    if (nRes.error) throw nRes.error;
    marks.value = (mRes.data ?? []) as VideoMark[];
    notes.value = (nRes.data ?? []) as VideoNote[];
    isFavorite.value = !!fRes.data;
  } catch (e: unknown) {
    err.value = e instanceof Error ? e.message : "오류가 발생했습니다.";
  } finally {
    loading.value = false;
  }
}

watch(videoIdRoute, loadAll, { immediate: true });

async function addMark() {
  if (!user.value || !video.value || !newMarkLabel.value.trim()) return;
  const sb = requireSupabase();
  const payload = {
    video_id: video.value.id,
    user_id: user.value.id,
    t_seconds: newMarkT.value,
    label: newMarkLabel.value.trim(),
    sort_order: marks.value.length,
  };
  const { data, error } = await sb.from("video_marks").insert(payload).select("*").single();
  if (error) throw error;
  marks.value = [...marks.value, data as VideoMark];
  newMarkLabel.value = "";
}

async function removeMark(id: string) {
  const sb = requireSupabase();
  const { error } = await sb.from("video_marks").delete().eq("id", id);
  if (error) throw error;
  marks.value = marks.value.filter((m) => m.id !== id);
}

async function addNote() {
  if (!user.value || !video.value || !newNoteBody.value.trim()) return;
  const sb = requireSupabase();
  const payload = {
    video_id: video.value.id,
    user_id: user.value.id,
    body: newNoteBody.value.trim(),
    t_seconds: newNoteT.value,
  };
  const { data, error } = await sb.from("video_notes").insert(payload).select("*").single();
  if (error) throw error;
  notes.value = [data as VideoNote, ...notes.value];
  newNoteBody.value = "";
  newNoteT.value = null;
}

async function removeNote(id: string) {
  const sb = requireSupabase();
  const { error } = await sb.from("video_notes").delete().eq("id", id);
  if (error) throw error;
  notes.value = notes.value.filter((n) => n.id !== id);
}

async function toggleFavorite() {
  if (!user.value || !video.value) return;
  const sb = requireSupabase();
  const vid = video.value.id;
  const uid = user.value.id;
  if (isFavorite.value) {
    const { error } = await sb.from("video_favorites").delete().eq("video_id", vid).eq("user_id", uid);
    if (error) throw error;
    isFavorite.value = false;
  } else {
    const { error } = await sb.from("video_favorites").insert({ video_id: vid, user_id: uid });
    if (error) throw error;
    isFavorite.value = true;
  }
}

function shareUrl(): string {
  const base = `${window.location.origin}/v/${video.value?.id ?? ""}`;
  const t = iframeStart.value > 0 ? iframeStart.value : 0;
  return t > 0 ? `${base}?t=${t}` : base;
}

async function copyShare() {
  await navigator.clipboard.writeText(shareUrl());
  alert("링크가 클립보드에 복사되었습니다.");
}

async function webShare() {
  const url = shareUrl();
  if (navigator.share) await navigator.share({ title: video.value?.title, url });
  else await copyShare();
}

function exportNotes() {
  if (!video.value) return;
  const blob = new Blob(
    [
      JSON.stringify(
        {
          video: { id: video.value.id, title: video.value.title },
          marks: marks.value,
          notes: notes.value,
          exportedAt: new Date().toISOString(),
        },
        null,
        2,
      ),
    ],
    { type: "application/json" },
  );
  const a = document.createElement("a");
  a.href = URL.createObjectURL(blob);
  a.download = `social-archive-notes-${video.value.id}.json`;
  a.click();
  URL.revokeObjectURL(a.href);
}
</script>

<template>
  <main class="page">
    <p v-if="loading" class="muted">불러오는 중…</p>
    <p v-else-if="err" class="error">{{ err }}</p>
    <template v-else-if="video">
      <div class="row" style="justify-content: space-between; align-items: flex-start; margin-bottom: 1rem">
        <div>
          <h1 style="margin-bottom: 0.25rem">{{ video.title }}</h1>
          <div>
            <span v-if="video.genres?.length" class="genre-row">
              <span v-for="gg in video.genres" :key="gg" class="tag">{{ gg }}</span>
            </span>
            <span v-if="video.difficulty != null" class="tag">Lv{{ video.difficulty }}</span>
          </div>
          <p v-if="video.og_description" class="muted">{{ video.og_description }}</p>
        </div>
        <div class="stack" style="align-items: flex-end">
          <button v-if="user" type="button" :class="isFavorite ? 'primary' : ''" @click="toggleFavorite">
            {{ isFavorite ? "★ 찜됨" : "☆ 찜하기" }}
          </button>
          <div class="row">
            <button type="button" @click="copyShare">링크 복사</button>
            <button type="button" @click="webShare">공유</button>
          </div>
          <button v-if="user" type="button" @click="exportNotes">마크·노트 내려받기 (JSON)</button>
        </div>
      </div>

      <div class="aspect-video" style="margin-bottom: 1.5rem">
        <iframe
          :key="iframeKey"
          :src="embedUrl"
          title="YouTube"
          allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture; web-share"
          allowfullscreen
        />
      </div>

      <div v-if="user" class="stack" style="margin-bottom: 2rem">
        <h2>구간 마크</h2>
        <div class="card stack">
          <div class="row" style="align-items: flex-end">
            <div class="grow" style="min-width: 100px">
              <label for="mts">시간(초)</label>
              <input id="mts" v-model.number="newMarkT" type="number" min="0" step="1" />
            </div>
            <div class="grow" style="min-width: 160px">
              <label for="mlb">라벨</label>
              <input id="mlb" v-model="newMarkLabel" type="text" placeholder="예: 기본 스텝" />
            </div>
            <button class="primary" type="button" @click="addMark">추가</button>
          </div>
          <ul v-if="marks.length" style="margin: 0; padding-left: 1.25rem">
            <li v-for="m in marks" :key="m.id" style="margin: 0.35rem 0">
              <button
                type="button"
                class="muted"
                style="border: none; padding: 0; background: none; cursor: pointer"
                @click="seekTo(Number(m.t_seconds))"
              >
                {{ Math.floor(Number(m.t_seconds)) }}초
              </button>
              — {{ m.label }}
              <button type="button" style="margin-left: 0.5rem; font-size: 0.85rem" @click="removeMark(m.id)">
                삭제
              </button>
            </li>
          </ul>
          <p v-else class="muted">마크가 없습니다.</p>
        </div>

        <h2>노트</h2>
        <div class="card stack">
          <div class="row" style="align-items: flex-end">
            <div style="width: 100px">
              <label for="nts">시간(초)</label>
              <input id="nts" v-model.number="newNoteT" type="number" min="0" step="1" placeholder="선택" />
            </div>
            <div class="grow">
              <label for="ntb">내용</label>
              <textarea id="ntb" v-model="newNoteBody" rows="3" placeholder="메모…" />
            </div>
            <button class="primary" type="button" @click="addNote">저장</button>
          </div>
          <ul v-if="notes.length" style="list-style: none; padding: 0; margin: 0">
            <li v-for="n in notes" :key="n.id" class="card" style="margin-top: 0.5rem">
              <div class="row" style="justify-content: space-between">
                <span v-if="n.t_seconds != null" class="muted">{{ Math.floor(Number(n.t_seconds)) }}초</span>
                <button type="button" @click="removeNote(n.id)">삭제</button>
              </div>
              <div style="white-space: pre-wrap">{{ n.body }}</div>
            </li>
          </ul>
        </div>
      </div>
      <p v-else class="muted">로그인하면 마크·노트·찜을 사용할 수 있습니다.</p>
    </template>
  </main>
</template>
