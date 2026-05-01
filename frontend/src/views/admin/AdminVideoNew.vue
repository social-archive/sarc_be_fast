<script setup lang="ts">
import { onMounted, ref } from "vue";
import { useRouter } from "vue-router";
import { useAuth } from "@/composables/useAuth";
import { requireSupabase } from "@/utils/supabase";
import { parseYoutubeId, youtubeThumbUrl } from "@/lib/youtube";
import GenreMultiSelect from "@/components/GenreMultiSelect.vue";

const router = useRouter();
const { user } = useAuth();

const youtubeInput = ref("");
const title = ref("");
const ogDescription = ref("");
const genresSelected = ref<string[]>([]);
const genreSuggestions = ref<string[]>([]);
/** 빈 문자열이면 미지정(null)으로 저장 */
const difficultySel = ref("");
const tagsRaw = ref("");
const isPublic = ref(true);

const busy = ref(false);
const err = ref("");

onMounted(async () => {
  try {
    const sb = requireSupabase();
    const { data } = await sb.from("videos").select("genres").limit(500);
    const set = new Set<string>();
    for (const row of data ?? []) {
      const gens = row as { genres: string[] | null };
      for (const g of gens.genres ?? []) {
        const t = g.trim();
        if (t) set.add(t);
      }
    }
    genreSuggestions.value = [...set].sort((a, b) => a.localeCompare(b, "ko"));
  } catch {
    genreSuggestions.value = [];
  }
});

async function submit() {
  if (!user.value) return;
  const yid = parseYoutubeId(youtubeInput.value);
  if (!yid) {
    err.value = "YouTube URL 또는 11자 video id를 입력하세요.";
    return;
  }
  if (!title.value.trim()) {
    err.value = "제목을 입력하세요.";
    return;
  }
  busy.value = true;
  err.value = "";
  const sb = requireSupabase();
  const tags = tagsRaw.value
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
  const uniqGenres = [...new Set(genresSelected.value.map((s) => s.trim()).filter(Boolean))];
  const { error } = await sb.from("videos").insert({
    owner_id: user.value.id,
    title: title.value.trim(),
    youtube_video_id: yid,
    thumbnail_url: youtubeThumbUrl(yid, "maxres"),
    og_description: ogDescription.value.trim() || null,
    is_public: isPublic.value,
    genres: uniqGenres,
    difficulty: difficultySel.value === "" ? null : Number(difficultySel.value),
    tags,
  });
  busy.value = false;
  if (error) {
    err.value = error.message;
    return;
  }
  router.push("/videos");
}
</script>

<template>
  <main class="page card admin-form-max">
    <h1>영상 등록</h1>
    <form class="stack" @submit.prevent="submit">
      <div>
        <label for="yt">YouTube URL 또는 Video ID</label>
        <input id="yt" v-model="youtubeInput" type="text" placeholder="https://youtube.com/watch?v=…" required />
      </div>
      <div>
        <label for="ti">제목</label>
        <input id="ti" v-model="title" type="text" required />
      </div>
      <div>
        <label for="og">요약 · OG 설명</label>
        <textarea id="og" v-model="ogDescription" rows="3" placeholder="링크 미리보기에 쓰이는 설명 (선택)" />
      </div>
      <GenreMultiSelect
        v-model="genresSelected"
        label="장르"
        hint="노션처럼 여러 개 선택 가능합니다. 검색 목록에서 고르거나, 새 이름 입력 후 Enter로 추가합니다."
        :suggestions="genreSuggestions"
        input-id="admin-genres"
      />
      <div class="row" style="align-items: flex-end">
        <div style="width: 100px">
          <label for="d">난이도</label>
          <select id="d" v-model="difficultySel" style="margin-top: 0.35rem">
            <option value="">—</option>
            <option v-for="n in 6" :key="n" :value="String(n)">{{ n }}</option>
          </select>
        </div>
        <div class="grow">
          <label for="tg">태그 (쉼표로 구분)</label>
          <input id="tg" v-model="tagsRaw" type="text" placeholder="예: 기본, 풋워크" />
        </div>
      </div>
      <label class="row" style="cursor: pointer; user-select: none">
        <input v-model="isPublic" type="checkbox" />
        공개 카탈로그에 표시
      </label>
      <p v-if="err" class="error">{{ err }}</p>
      <button class="primary" type="submit" :disabled="busy">등록</button>
    </form>
    <RouterLink to="/admin" class="muted" style="display: inline-block; margin-top: 1rem">← 관리 홈</RouterLink>
  </main>
</template>

<style scoped>
.admin-form-max {
  max-width: 560px;
}
</style>
