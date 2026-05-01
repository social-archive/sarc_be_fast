<script setup lang="ts">
import { computed, onMounted, ref, watch } from "vue";
import { useRoute, RouterLink } from "vue-router";
import { useAuth } from "@/composables/useAuth";
import { requireSupabase } from "@/utils/supabase";
import type { Video } from "@/types/database";
import { youtubeThumbUrl } from "@/lib/youtube";
import GenreMultiSelect from "@/components/GenreMultiSelect.vue";

const route = useRoute();
const { user } = useAuth();

const videos = ref<Video[]>([]);
const favoriteIds = ref<Set<string>>(new Set());
const loading = ref(true);
const err = ref("");

const search = ref("");
const genreFiltersSelected = ref<string[]>([]);
const difficultyFilter = ref<string>("");
const favoritesOnly = computed(() => route.query.favorites === "1");

const genres = computed(() => {
  const s = new Set<string>();
  for (const v of videos.value) {
    for (const g of v.genres ?? []) {
      if (g.trim()) s.add(g.trim());
    }
  }
  return [...s].sort();
});

const filtered = computed(() => {
  let list = [...videos.value];
  if (favoritesOnly.value && user.value) {
    list = list.filter((v) => favoriteIds.value.has(v.id));
  }
  const gfs = genreFiltersSelected.value.filter((x) => x.trim());
  if (gfs.length > 0) {
    list = list.filter((v) => {
      const gs = new Set((v.genres ?? []).map((x) => x.trim().toLowerCase()));
      return gfs.every((f) => gs.has(f.trim().toLowerCase()));
    });
  }
  const d = difficultyFilter.value;
  if (d) list = list.filter((v) => String(v.difficulty ?? "") === d);
  const q = search.value.trim().toLowerCase();
  if (q) {
    list = list.filter(
      (v) =>
        v.title.toLowerCase().includes(q) ||
        v.tags.some((t) => t.toLowerCase().includes(q)) ||
        (v.genres ?? []).some((g) => g.toLowerCase().includes(q)) ||
        (v.og_description?.toLowerCase().includes(q) ?? false),
    );
  }
  return list;
});

async function loadFavorites() {
  if (!user.value) {
    favoriteIds.value = new Set();
    return;
  }
  const sb = requireSupabase();
  const { data, error } = await sb
    .from("video_favorites")
    .select("video_id")
    .eq("user_id", user.value.id);
  if (error) throw error;
  favoriteIds.value = new Set((data ?? []).map((r: { video_id: string }) => r.video_id));
}

async function loadVideos() {
  if (favoritesOnly.value && !user.value) {
    videos.value = [];
    favoriteIds.value = new Set();
    loading.value = false;
    err.value = "";
    return;
  }
  const sb = requireSupabase();
  loading.value = true;
  err.value = "";
  try {
    if (favoritesOnly.value && user.value) {
      const { data, error } = await sb
        .from("video_favorites")
        .select("video_id, videos (*)")
        .eq("user_id", user.value.id);
      if (error) throw error;
      videos.value = (data ?? [])
        .map((row: { videos: Video | Video[] | null }) => {
          const x = row.videos;
          return Array.isArray(x) ? (x[0] ?? null) : x;
        })
        .filter((v): v is Video => v != null);
    } else {
      const { data, error } = await sb
        .from("videos")
        .select("*")
        .eq("is_public", true)
        .order("created_at", { ascending: false });
      if (error) throw error;
      videos.value = (data ?? []) as Video[];
      await loadFavorites();
    }
  } catch (e: unknown) {
    err.value = e instanceof Error ? e.message : "목록을 불러오지 못했습니다.";
    videos.value = [];
  } finally {
    loading.value = false;
  }
}

onMounted(loadVideos);
watch(
  () => [route.query.favorites, user.value?.id],
  () => loadVideos(),
);

function thumb(v: Video): string {
  return v.thumbnail_url ?? youtubeThumbUrl(v.youtube_video_id);
}
</script>

<template>
  <main class="page">
    <h1>{{ favoritesOnly ? "찜한 영상" : "영상 목록" }}</h1>
    <p v-if="favoritesOnly && !user" class="error">찜 목록은 로그인 후 이용할 수 있습니다.</p>

    <div class="card stack" style="margin-bottom: 1rem">
      <div class="row wrap-filters">
        <input v-model="search" class="grow search-wide" type="search" placeholder="제목·태그·장르 검색" />
        <GenreMultiSelect
          v-model="genreFiltersSelected"
          label="장르 필터"
          hint="복수 선택 — 표시되는 영상은 선택한 장르를 모두 포함합니다."
          :suggestions="genres"
          input-id="list-genre-filter"
          compact
          class="grow"
          style="min-width: min(280px, 100%)"
        />
        <div style="min-width: 100px">
          <label for="diff-sel">난이도</label>
          <select id="diff-sel" v-model="difficultyFilter" style="margin-top: 0.35rem">
            <option value="">전체</option>
            <option v-for="n in 6" :key="n" :value="String(n)">{{ n }}</option>
          </select>
        </div>
      </div>
    </div>

    <p v-if="loading" class="muted">불러오는 중…</p>
    <p v-else-if="err" class="error">{{ err }}</p>
    <p v-else-if="!filtered.length" class="muted">표시할 영상이 없습니다.</p>

    <div v-else class="grid-videos">
      <article v-for="v in filtered" :key="v.id" class="card video-card">
        <RouterLink :to="`/v/${v.id}`" class="thumb-wrap" style="display: block; color: inherit">
          <img :src="thumb(v)" :alt="v.title" loading="lazy" />
          <span v-if="user && favoriteIds.has(v.id)" class="fav-btn on" @click.prevent>★</span>
        </RouterLink>
        <div class="body">
          <RouterLink :to="`/v/${v.id}`" style="color: inherit; font-weight: 600; text-decoration: none">
            {{ v.title }}
          </RouterLink>
          <div style="margin-top: 0.35rem">
            <span v-for="gg in v.genres ?? []" :key="gg" class="tag">{{ gg }}</span>
            <span v-if="v.difficulty != null" class="tag">Lv{{ v.difficulty }}</span>
          </div>
        </div>
      </article>
    </div>
  </main>
</template>
