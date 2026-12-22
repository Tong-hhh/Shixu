<script setup lang="ts">
import { Clock3 } from "lucide-vue-next";
import { duration } from "../domain";
import { storeToRefs } from "pinia";
import { useTasksStore } from "../stores/tasks";

const { stats } = storeToRefs(useTasksStore());
</script>
<template>
  <div class="summary flex">
    <b>任务进度</b
    ><progress :value="stats.done" :max="stats.total || 1"></progress
    ><span>{{ stats.done }} / {{ stats.total }} 已完成</span
    ><i class="grow" /><Clock3 />剩余 {{ duration(stats.left) }}
  </div>
</template>
