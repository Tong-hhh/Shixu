<script setup lang="ts">
import { ref, onMounted } from "vue";
import { HardDrive } from "lucide-vue-next";
import { timestamp, plan, describe } from "../domain";
import { snapshots } from "../services/backup";
import type { Board } from "../types/task";

defineProps<{ frequency: number }>();
const emit = defineEmits<{
  close: [];
  replace: [board: Board];
  frequency: [value: number];
  confirm: [text: string, fn: () => unknown];
}>();
const names = ref<string[]>([]),
  selected = ref(""),
  preview = ref<Board | null>(),
  error = ref(""),
  busy = ref(false);
const keywords: Record<string, string> = {
  auto: "自动",
  manual: "手动",
  safety: "恢复前",
};
async function run(fn: () => Promise<void>) {
  if (busy.value) return;
  busy.value = true;
  error.value = "";
  try {
    await fn();
  } catch (e) {
    error.value = String(e);
  } finally {
    busy.value = false;
  }
}
async function select(name: string) {
  selected.value = name;
  preview.value = null;
  if (name) preview.value = await snapshots.preview(name);
}
async function reload(name?: string) {
  names.value = await snapshots.list();
  await select(name || names.value[0]);
}
onMounted(() => {
  run(() => reload());
});
function remove() {
  emit("confirm", "删除这份快照？当前日程不受影响。", () =>
    run(async () => {
      await snapshots.remove(selected.value);
      await reload();
    }),
  );
}
function restore() {
  emit(
    "confirm",
    "将先备份当前数据，再替换全部任务、备注和项目。保留操作日志并重新安排提醒。",
    () =>
      run(async () => emit("replace", await snapshots.restore(selected.value))),
  );
}
</script>
<template>
  <section class="sheet archive" role="dialog">
    <header>
      <strong><HardDrive />备份快照</strong
      ><button @click="emit('close')">关闭</button>
    </header>
    <div class="flex">
      自动备份<select
        :value="frequency"
        @change="emit('frequency', +($event.target as HTMLSelectElement).value)"
      >
        <option
          v-for="(value, i) in [-1, 0, 300, 900, 3600, 86400]"
          :key="value"
          :value="value"
        >
          {{
            ["关闭", "每次保存", "每 5 分钟", "每 15 分钟", "每小时", "每天"][i]
          }}
        </option>
      </select>
      <i class="grow" /><button
        class="primary"
        :disabled="busy"
        @click="run(async () => reload(await snapshots.create()))"
      >
        立即备份
      </button>
    </div>
    <small
      >时序运行时按所选频率检查变更。保留最近 100
      份自动快照，手动和恢复前快照需自行删除。</small
    >
    <div class="split grow">
      <div class="scroll">
        <button
          v-for="name in names"
          :key="name"
          :disabled="busy"
          :class="{ chosen: selected === name }"
          @click="run(() => select(name))"
        >
          {{ timestamp(Number(name.split("_")[0]) / 1000) }} ·
          {{ keywords[name.split("_")[1]] }}
        </button>
        <p v-if="!names.length">暂无快照</p>
      </div>
      <div class="scroll" v-if="preview">
        <b
          >{{ preview.projects.length }} 个项目 ·
          {{ preview.jobs.length }} 个任务</b
        >
        <div class="event" v-for="j in preview.jobs" :key="j.id">
          <small>{{ describe(j) }}</small>
          <span :class="{ strike: j.done }">{{
            [preview.projects.find((p) => p.id === j.project)?.name, j.name]
              .filter(Boolean)
              .join(" · ")
          }}</span>
        </div>
        <h3>项目</h3>
        <p v-for="p in preview.projects" :key="p.id">
          {{ p.name }} · {{ plan(p) }}
        </p>
      </div>
    </div>
    <small class="orange" v-if="error">{{ error }}</small>
    <footer>
      <button class="danger" :disabled="busy || !selected" @click="remove">
        删除快照</button
      ><i class="grow" /><button
        class="primary"
        :disabled="busy || !preview"
        @click="restore"
      >
        恢复此快照
      </button>
    </footer>
  </section>
</template>
