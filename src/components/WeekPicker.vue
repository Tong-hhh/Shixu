<script setup lang="ts">
import { ChevronLeft, ChevronRight } from "lucide-vue-next";
import { day, weekday } from "../domain";
import { storeToRefs } from "pinia";
import { useTasksStore } from "../stores/tasks";
import { usePlannerStore } from "../stores/planner";

const { date, today, week } = storeToRefs(useTasksStore());
const { count } = useTasksStore();
const { go } = usePlannerStore();
</script>
<template>
  <div class="week">
    <button title="上一周" @click="go('date', day(date, -7))">
      <ChevronLeft />
    </button>
    <button
      v-for="d in week"
      :key="d"
      class="weekday"
      :class="{ green: today === d, selected: d === date }"
      @click="go('date', d)"
    >
      <small>{{ weekday(d) }}</small><b>{{ new Date(d).getDate() }}</b
      ><i :style="{ opacity: count('date', d) ? 1 : 0 }"></i>
    </button>
    <button title="下一周" @click="go('date', day(date, 7))">
      <ChevronRight />
    </button>
  </div>
</template>
