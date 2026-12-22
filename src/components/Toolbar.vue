<script setup lang="ts">
import { CalendarDays, ChevronDown, Pencil, Plus } from "lucide-vue-next";
import { full } from "../domain";
import { storeToRefs } from "pinia";
import { useTasksStore } from "../stores/tasks";
import { usePlannerStore } from "../stores/planner";
import { useSettingsStore } from "../stores/settings";
import SearchBar from "./SearchBar.vue";
import { ref } from "vue";

const { date, page, today, query, inMonth } = storeToRefs(useTasksStore());
const { title, dialog, current } = storeToRefs(usePlannerStore());
const { go, project, create } = usePlannerStore();
const { monthly } = storeToRefs(useSettingsStore());
const { display } = useSettingsStore();
const search = ref<InstanceType<typeof SearchBar>>();
defineExpose({ focus: () => search.value?.focus() });
</script>
<template>
  <div class="toolbar flex">
    <h1 class="truncate">{{ title }}</h1>
    <template v-if="page === 'date'"
      ><button class="tile" @click="dialog = 'date'">
        <CalendarDays class="green" />{{ full(date) }}<ChevronDown /></button
      ><button v-if="date !== today" class="green" @click="go('date')">
        今天
      </button></template
    >
    <div class="segment" v-if="page === 'all'">
      <button :class="{ on: !monthly }" @click="display(false)">列表</button
      ><button :class="{ on: monthly }" @click="display(true)">月历</button>
    </div>
    <button v-if="current" title="编辑项目" @click="project(current)">
      <Pencil /></button
    ><i class="grow" />
    <SearchBar
      ref="search"
      v-model="query"
      :placeholder="inMonth ? '搜索任务' : '搜索当前列表'"
    /><button class="primary" @click="create">
      <Plus />{{ page === "long" ? "新建长期项目" : "新建任务" }}
    </button>
  </div>
</template>
