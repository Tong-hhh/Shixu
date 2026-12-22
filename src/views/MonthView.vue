<script setup lang="ts">
import { ChevronLeft, ChevronRight, Inbox } from "lucide-vue-next";
import { ym, month, period, periods, hm, weekday } from "../domain";
import { storeToRefs } from "pinia";
import { useTasksStore } from "../stores/tasks";
import { usePlannerStore } from "../stores/planner";
import { useProjectsStore } from "../stores/projects";

const { view, today, groups, cells, week } = storeToRefs(useTasksStore());
const { go } = usePlannerStore();
const { tint } = useProjectsStore();
</script>
<template>
  <div class="flex">
    <h2>{{ ym(view) }}</h2>
    <button class="tile" title="上个月" @click="view = month(view, -1)">
      <ChevronLeft /></button
    ><button class="tile" title="下个月" @click="view = month(view, 1)">
      <ChevronRight /></button
    ><button class="green" @click="view = month(today)">本月</button
    ><i class="grow" /><button
      class="green"
      @click="go('unscheduled', today, true)"
    >
      <Inbox />未排期 {{ groups.get("未排期")?.length || 0 }}
    </button>
  </div>
  <div
    class="grid7 month grow"
    :style="{
      gridTemplateRows: '20px repeat(' + cells.length / 7 + ', minmax(0,1fr))',
    }"
  >
    <small v-for="d in week" :key="weekday(d)">{{ weekday(d) }}</small>
    <button
      v-for="{ d, list } in cells"
      :key="d"
      :title="
        list
          .map(
            (e) =>
              (e.j.period != null ? periods[period(e.t)] : hm(e.t)) +
              ' ' +
              e.j.name,
          )
          .join('\n')
      "
      :class="{ fade: month(d) !== view, chosen: d === today }"
      @click="go('date', d, true)"
    >
      <b>{{ new Date(d).getDate() }}</b>
      <span
        v-for="e in list.slice(0, 2)"
        class="truncate"
        :class="{ strike: e.j.done }"
        :style="{ color: tint(e.j) }"
        :key="e.j.id + e.i"
        >{{ e.j.name }}</span><small v-if="list.length > 2"
        >+{{ list.length - 2 }}</small
      >
    </button>
  </div>
</template>
