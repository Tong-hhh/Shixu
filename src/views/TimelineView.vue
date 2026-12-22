<script setup lang="ts">
import { CalendarPlus } from "lucide-vue-next";
import { storeToRefs } from "pinia";
import { useTasksStore } from "../stores/tasks";
import { usePlannerStore } from "../stores/planner";
import ProgressBar from "../components/ProgressBar.vue";
import TaskCard from "../components/TaskCard.vue";

const { page, date, groups, query, visible } = storeToRefs(useTasksStore());
const { create } = usePlannerStore();
</script>
<template>
  <ProgressBar />
  <div class="timeline scroll grow" :key="page + date">
    <section v-for="[key, list] in groups" :key="key">
      <div class="group flex">
        {{ key }}
        <hr class="grow" />
      </div>
      <TaskCard v-for="e in list" :key="e.j.id + e.i" :e="e" />
    </section>
    <div v-if="!visible.length" class="empty">
      <CalendarPlus />{{ query ? "没有匹配的任务" : "还没有任务"
      }}<button class="green" v-if="!query" @click="create">＋ 添加任务</button>
    </div>
  </div>
</template>
