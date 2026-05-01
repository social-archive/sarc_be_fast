<script setup lang="ts">
import { computed, ref } from "vue";

const props = withDefaults(
  defineProps<{
    modelValue: string[];
    suggestions: string[];
    label?: string;
    hint?: string;
    placeholder?: string;
    inputId?: string;
    /** 목록에서는 입력란 조금 줄임 */
    compact?: boolean;
  }>(),
  {
    label: "장르",
    hint: "",
    placeholder: "검색 또는 새 장르 입력 후 Enter",
    inputId: "genre-multi",
    compact: false,
  },
);

const emit = defineEmits<{ "update:modelValue": [v: string[]] }>();

const query = ref("");
const focused = ref(false);

const filteredSuggestions = computed(() => {
  const sel = new Set(props.modelValue.map((x) => x.toLowerCase()));
  let list = props.suggestions.filter((s) => s.trim() && !sel.has(s.trim().toLowerCase()));
  const q = query.value.trim().toLowerCase();
  if (q) list = list.filter((s) => s.toLowerCase().includes(q));
  return [...new Set(list.map((s) => s.trim()))].sort((a, b) => a.localeCompare(b)).slice(0, 14);
});

const createLabel = computed(() => query.value.trim());

const showPanel = computed(
  () => focused.value && (filteredSuggestions.value.length > 0 || canCreate.value),
);

const canCreate = computed(() => {
  const t = query.value.trim();
  if (!t) return false;
  return !props.modelValue.some((x) => x.trim().toLowerCase() === t.toLowerCase());
});

function addItem(raw: string) {
  const t = raw.trim();
  if (!t) return;
  if (props.modelValue.some((x) => x.trim().toLowerCase() === t.toLowerCase())) return;
  emit("update:modelValue", [...props.modelValue, t]);
  query.value = "";
}

function remove(index: number) {
  emit(
    "update:modelValue",
    props.modelValue.filter((_, i) => i !== index),
  );
}

function pickSuggestion(s: string) {
  addItem(s);
}

function onBlur() {
  setTimeout(() => {
    focused.value = false;
  }, 150);
}

function onkeydown(e: KeyboardEvent) {
  if (e.key === "Enter") {
    e.preventDefault();
    if (filteredSuggestions.value.length === 1 && query.value.trim()) {
      const only = filteredSuggestions.value[0];
      if (only) pickSuggestion(only);
      return;
    }
    const exact = filteredSuggestions.value.find(
      (s) => s.toLowerCase() === query.value.trim().toLowerCase(),
    );
    if (exact) {
      pickSuggestion(exact);
      return;
    }
    if (canCreate.value) addItem(query.value);
  }
  if (e.key === "Escape") focused.value = false;
}
</script>

<template>
  <div class="genre-multi">
    <label v-if="label" :for="inputId">{{ label }}</label>
    <span v-if="hint" class="muted field-hint" style="display: block">{{ hint }}</span>

    <div class="genre-multi-shell" :class="{ compact }">
      <div v-if="modelValue.length" class="genre-multi-chips">
        <span v-for="(g, i) in modelValue" :key="g + i" class="genre-multi-chip tag">
          {{ g }}
          <button type="button" class="genre-multi-chip-x" aria-label="제거" @click="remove(i)">×</button>
        </span>
      </div>
      <div class="genre-multi-field">
        <input
          :id="inputId"
          v-model="query"
          type="text"
          class="genre-multi-input"
          :placeholder="compact ? '장르 검색·추가…' : placeholder"
          autocomplete="off"
          spellcheck="false"
          @keydown="onkeydown"
          @focus="focused = true"
          @blur="onBlur"
        />
        <div v-if="showPanel" class="genre-multi-dropdown" role="listbox">
          <button
            v-for="s in filteredSuggestions"
            :key="'s-' + s"
            type="button"
            class="genre-multi-opt"
            @mousedown.prevent="pickSuggestion(s)"
          >
            {{ s }}
          </button>
          <button
            v-if="canCreate"
            type="button"
            class="genre-multi-opt create"
            @mousedown.prevent="addItem(query)"
          >
            새 장르 추가: 「{{ createLabel }}」
          </button>
        </div>
      </div>
    </div>
  </div>
</template>

<style scoped>
.genre-multi-shell {
  position: relative;
  border: 1px solid var(--border);
  border-radius: 10px;
  background: #0f0f16;
  padding: 0.45rem 0.55rem;
  min-height: 2.65rem;
}

.genre-multi-shell.compact {
  min-height: 2.2rem;
  padding: 0.35rem 0.45rem;
}

.genre-multi-chips {
  display: flex;
  flex-wrap: wrap;
  gap: 0.35rem;
  margin-bottom: 0.35rem;
}

.genre-multi-chip {
  display: inline-flex;
  align-items: center;
  gap: 0.25rem;
  padding: 0.12rem 0.35rem 0.12rem 0.5rem;
}

.genre-multi-chip-x {
  margin: 0;
  padding: 0 0.2rem;
  border: none;
  background: transparent;
  color: var(--muted);
  cursor: pointer;
  font-size: 1.1rem;
  line-height: 1;
  border-radius: 4px;
}

.genre-multi-chip-x:hover {
  color: var(--text);
  background: #2e2e42;
}

.genre-multi-field {
  position: relative;
}

.genre-multi-input {
  width: 100%;
  margin: 0;
  padding: 0.35rem 0.25rem;
  border: none;
  border-radius: 6px;
  background: transparent;
  outline: none;
}

.genre-multi-dropdown {
  position: absolute;
  left: -1px;
  right: -1px;
  top: 100%;
  margin-top: 4px;
  z-index: 50;
  max-height: 220px;
  overflow-y: auto;
  border: 1px solid var(--border);
  border-radius: 10px;
  background: var(--surface);
  box-shadow: 0 8px 24px rgba(0, 0, 0, 0.35);
}

.genre-multi-opt {
  display: block;
  width: 100%;
  text-align: left;
  padding: 0.5rem 0.65rem;
  border: none;
  border-radius: 0;
  border-bottom: 1px solid var(--border);
  background: transparent;
  color: var(--text);
  font: inherit;
  cursor: pointer;
}

.genre-multi-opt:last-child {
  border-bottom: none;
}

.genre-multi-opt:hover {
  background: #2e2e42;
}

.genre-multi-opt.create {
  color: var(--accent);
  font-weight: 600;
}

.compact .genre-multi-chips {
  margin-bottom: 0;
}
.compact .genre-multi-chip {
  font-size: 0.72rem;
  padding: 0.06rem 0.25rem 0.06rem 0.35rem;
}
</style>
