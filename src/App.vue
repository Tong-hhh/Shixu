<script setup lang="ts">
import { storeToRefs } from "pinia";
import { useTasksStore } from "./stores/tasks";
import { usePlannerStore } from "./stores/planner";
import { useBoardStore } from "./stores/board";
import { useSettingsStore } from "./stores/settings";
import Sidebar from "./components/Sidebar.vue";
import Toolbar from "./components/Toolbar.vue";
import WeekPicker from "./components/WeekPicker.vue";
import DatePicker from "./components/DatePicker.vue";
import TaskMenu from "./components/TaskMenu.vue";
import TaskEditor from "./dialogs/TaskEditor.vue";
import ProjectEditor from "./dialogs/ProjectEditor.vue";
import ConfirmDialog from "./dialogs/ConfirmDialog.vue";
import MonthView from "./views/MonthView.vue";
import ProjectView from "./views/ProjectView.vue";
import TimelineView from "./views/TimelineView.vue";
import HistoryView from "./views/HistoryView.vue";
import BackupView from "./views/BackupView.vue";
import { ref } from "vue";
import { native } from "./services/storage";
import { useDesktop } from "./composables/useDesktop";

const { page, date, inMonth } = storeToRefs(useTasksStore());
const { dialog, edit, menu } = storeToRefs(usePlannerStore());
const { go, put, remove, confirmAction, restore } = usePlannerStore();
const data = useBoardStore();
const { loaded, frequency, busy, error, backupError, alertError } =
  storeToRefs(useBoardStore());
const { clearHistory, changeFrequency } = useBoardStore();
const { size } = storeToRefs(useSettingsStore());

const mac = navigator.platform.includes("Mac");
const toolbar = ref<InstanceType<typeof Toolbar>>();
const editor = ref<InstanceType<typeof TaskEditor>>();
useDesktop(
  () => toolbar.value?.focus(),
  () => editor.value?.closeCalendar(),
);
</script>
<template>
  <div
    v-if="loaded"
    class="shell"
    :class="{ mac: mac && native }"
    :style="{ '--fs': size + 'px' }"
    @click="menu = null"
  >
    <div v-if="mac && native" data-tauri-drag-region class="drag"></div>

    <Sidebar />
    <main>
      <Toolbar ref="toolbar" />
      <WeekPicker v-if="page === 'date'" />
      <ProjectView v-if="page === 'long'" />
      <MonthView v-else-if="inMonth" />
      <TimelineView v-else />
    </main>
    <TaskMenu />
    <DatePicker
      v-if="dialog === 'date'"
      :value="date"
      @close="dialog = ''"
      @choose="go('date', $event)"
    />
    <div class="veil" v-else-if="dialog">
      <TaskEditor
        v-if="dialog === 'task' && edit && 'minutes' in edit"
        ref="editor"
        :item="edit"
        :board="data.board"
        :busy="busy"
        @close="dialog = ''"
        @save="put($event)"
        @remove="remove"
      />
      <ProjectEditor
        v-else-if="dialog === 'project' && edit && 'hue' in edit"
        :item="edit"
        :board="data.board"
        :busy="busy"
        @close="dialog = ''"
        @save="put($event)"
        @remove="remove"
      />
      <HistoryView
        v-else-if="dialog === 'history'"
        :board="data.board"
        @close="dialog = ''"
        @clear="
          confirmAction('所有记录将永久删除。任务和项目会保留。', clearHistory)
        "
      />
      <BackupView
        v-else-if="dialog === 'backup'"
        :frequency="frequency"
        @close="dialog = ''"
        @confirm="confirmAction"
        @frequency="changeFrequency"
        @replace="restore"
      />
    </div>
    <ConfirmDialog />
  </div>
  <div class="notice" v-if="error || backupError || alertError">
    {{ error || backupError || alertError }}
    <button v-if="loaded" @click="error = backupError = alertError = ''">
      关闭
    </button>
  </div>
</template>
