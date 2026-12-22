<script setup lang="ts">
import { ref } from "vue";
import EditorShell from "./EditorShell.vue";
import type { Board } from "../types/task";
import type { Project } from "../types/project";
import { Check } from "lucide-vue-next";
import { colors } from "../domain";

const props = defineProps<{ item: Project; board: Board; busy: boolean }>();
const emit = defineEmits<{ close: []; remove: []; save: [item: Project] }>();
const initial = props.item;
const item = ref<Project>(JSON.parse(JSON.stringify(initial)));
const exists = props.board.projects.some((i) => i.id === initial.id);
const title =
  (exists ? "编辑" : "新建") + (initial.longTerm ? "长期项目" : "项目");
const hasMonth = ref(!!item.value.longTerm?.month);
const plan = ref(
  item.value.longTerm?.month || {
    year: new Date().getFullYear(),
    month: new Date().getMonth() + 1,
  },
);

function submit() {
  if (!item.value.name.trim()) return;
  const saved = { ...item.value, name: item.value.name.trim(), sample: false };
  if (initial.longTerm)
    saved.longTerm = hasMonth.value ? { month: { ...plan.value } } : {};
  emit("save", saved);
}
</script>
<template>
  <EditorShell
    v-model="item.name"
    :title="title"
    :busy="busy"
    :exists="exists"
    @submit="submit"
    @close="emit('close')"
    @remove="emit('remove')"
    project
  >
    <div class="field">
      <span>项目颜色</span>
      <div class="flex">
        <button
          type="button"
          v-for="(c, i) in colors"
          :key="c"
          class="swatch"
          :style="{ background: c }"
          :aria-label="'颜色' + (i + 1)"
          @click="item.hue = i"
        >
          <Check v-if="i === item.hue" />
        </button>
      </div>
    </div>
    <div class="field" v-if="initial.longTerm">
      <span>时间</span>
      <div class="flex">
        <select v-model="hasMonth">
          <option :value="false">不设时间</option>
          <option :value="true">指定月份</option>
        </select>
        <template v-if="hasMonth"
          ><input
            type="number"
            min="1"
            max="9999"
            required
            v-model.number="plan.year"
            style="width: 98px"
          />年
          <select v-model="plan.month">
            <option v-for="m in 12" :key="m" :value="m">{{ m }}月</option>
          </select></template
        >
      </div>
    </div>
  </EditorShell>
</template>
