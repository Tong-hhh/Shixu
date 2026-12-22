<script setup lang="ts">
import { Bell, Check, Ellipsis } from "lucide-vue-next";
import { duration, periods, period, hm } from "../domain";
import { storeToRefs } from "pinia";
import { useBoardStore } from "../stores/board";
import { useTasksStore } from "../stores/tasks";
import { usePlannerStore } from "../stores/planner";
import { useProjectsStore } from "../stores/projects";
import type { Entry } from "../types/task";
import { computed } from "vue";

const { busy } = storeToRefs(useBoardStore());
const { now } = storeToRefs(useTasksStore());
const { openMenu, toggle, task } = usePlannerStore();
const { index } = storeToRefs(useProjectsStore());
const { tint } = useProjectsStore();
const props = defineProps<{ e: Entry }>();
const project = computed(() =>
  props.e.j.project ? index.value.get(props.e.j.project) : undefined,
);
function active(e: Entry) {
  return (
    !e.j.done &&
    e.t != null &&
    e.end != null &&
    e.t <= now.value &&
    now.value < e.end
  );
}
</script>
<template>
  <div
    class="task"
    :class="{ done: e.j.done, active: active(e) }"
    @contextmenu.prevent="openMenu($event, e)"
  >
    <div class="time">
      <b>{{
        e.t == null
          ? "待定"
          : e.j.period != null
            ? periods[period(e.t)]
            : hm(e.t)
      }}</b><small v-if="e.t != null && e.j.period == null">{{
        hm(e.end!)
      }}</small>
    </div>
    <i class="bar" :style="{ background: tint(e.j) }"></i>
    <button
      class="check"
      :aria-label="e.j.done ? '标为未完成' : '完成任务'"
      :disabled="busy"
      @click="toggle(e.j)"
    >
      <Check v-if="e.j.done" />
    </button>
    <button
      class="details grow"
      @click="task(e.j)"
      :title="e.j.name + '\n' + e.j.note"
    >
      <span class="flex grow namepart"
        ><span class="truncate" :class="{ strike: e.j.done }">{{
          e.j.name
        }}</span
        ><small v-if="e.j.extraStarts?.length"
          >{{ e.j.extraStarts.length + 1 }} 次</small
        ><Bell v-if="!e.j.done && e.j.lead >= 0"
      /></span>
      <span class="flex meta"
        ><span class="green" v-if="active(e)">{{
          e.j.period == null ? "计划中" : "当前时段"
        }}</span>
        <span
          class="orange"
          v-else-if="!e.j.done && e.end != null && e.end <= now"
          >{{ e.i < (e.j.extraStarts?.length || 0) ? "已过" : "已超时" }}</span
        >
        <span
          v-if="project"
          class="pill truncate"
          :style="{ color: tint(e.j), background: tint(e.j) + '1a' }"
          >{{ project.name }}</span><span class="duration">{{
          duration(e.j.minutes)
        }}</span></span
      ></button
    ><button class="green" title="更多操作" @click.stop="openMenu($event, e)">
      <Ellipsis />
    </button>
  </div>
</template>
