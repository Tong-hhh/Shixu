<script setup lang="ts">
import { Check, Plus, History, HardDrive, Trash2 } from "lucide-vue-next";
import { colors } from "../domain";
import { storeToRefs } from "pinia";
import { useBoardStore } from "../stores/board";
import { useSettingsStore } from "../stores/settings";
import { useProjectsStore } from "../stores/projects";
import { usePlannerStore } from "../stores/planner";
import { useTasksStore } from "../stores/tasks";

const { board } = storeToRefs(useBoardStore());
const { size } = storeToRefs(useSettingsStore());
const { font } = useSettingsStore();
const { regular, long } = storeToRefs(useProjectsStore());
const { nav, dialog } = storeToRefs(usePlannerStore());
const { go, project, clearSamples } = usePlannerStore();
const { page } = storeToRefs(useTasksStore());
const { count } = useTasksStore();
</script>
<template>
  <aside>
    <div class="brand">
      <i class="logo"><Check /></i><b class="grow">时序</b
      ><label class="font green"
        >Aᴀ 字号<select
          aria-label="列表字号"
          :value="size"
          @change="font(+($event.target as HTMLSelectElement).value)"
        >
          <option v-for="v in [15, 16, 18, 20, 22]" :value="v" :key="v">
            {{ v }} 磅{{ v === 18 ? "（默认）" : "" }}
          </option>
        </select></label
      >
    </div>
    <button
      v-for="[p, text, icon] in nav"
      :key="p"
      :class="{ chosen: page === p }"
      @click="go(p)"
    >
      <component :is="icon" /><span class="grow">{{ text }}</span
      ><small>{{ p === "long" ? long.length : count(p) }}</small>
    </button>
    <hr />
    <div class="projectTitle flex">
      <small class="grow">我的项目 {{ regular.length }}</small
      ><button title="新建项目" @click="project()"><Plus /></button>
    </div>
    <div class="grow scroll">
      <button
        v-for="p in regular"
        :key="p.id"
        :class="{ chosen: page === p.id }"
        @click="go(p.id)"
        @contextmenu.prevent="project(p)"
      >
        <i class="dot" :style="{ background: colors[p.hue] }"></i
        ><span class="grow truncate">{{ p.name }}</span
        ><small>{{ count(p.id) }}</small>
      </button>
    </div>
    <button class="green" @click="dialog = 'history'">
      <History />操作日志
    </button>
    <button class="green" @click="dialog = 'backup'">
      <HardDrive />备份快照
    </button>
    <button
      class="clear"
      v-if="
        board.projects.some((p) => p.sample) || board.jobs.some((j) => j.sample)
      "
      @click="clearSamples"
    >
      <Trash2 />清除示例数据
    </button>
  </aside>
</template>
