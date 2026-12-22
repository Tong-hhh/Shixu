<script setup lang="ts">
import { Pencil, Folder } from "lucide-vue-next";
import { colors, plan } from "../domain";
import { storeToRefs } from "pinia";
import { useProjectsStore } from "../stores/projects";
import { useTasksStore } from "../stores/tasks";
import { usePlannerStore } from "../stores/planner";

const { long } = storeToRefs(useProjectsStore());
const { query } = storeToRefs(useTasksStore());
const { match } = useTasksStore();
const { project, create } = usePlannerStore();
</script>
<template>
  <div class="grow scroll">
    <button
      v-for="p in long.filter((p) => match(p.name))"
      class="task wide"
      :key="p.id"
      @click="project(p)"
    >
      <i class="dot" :style="{ background: colors[p.hue] }"></i
      ><span class="grow truncate">{{ p.name }}</span
      ><small>{{ p.longTerm?.month ? plan(p) : "未指定月份" }}</small
      ><Pencil />
    </button>
    <div v-if="!long.some((p) => match(p.name))" class="empty">
      <Folder />{{ query ? "没有匹配的项目" : "还没有长期项目"
      }}<button v-if="!query" class="green" @click="create">
        ＋ 添加长期项目
      </button>
    </div>
  </div>
</template>
