<script setup lang="ts">
import { ref, computed } from "vue";
import { History } from "lucide-vue-next";
import type { Board } from "../types/task";
import { instant, timestamp } from "../domain";
import SearchBar from "../components/SearchBar.vue";

const props = defineProps<{ board: Board }>();
const emit = defineEmits(["close", "clear"]);
const query = ref("");
const records = computed(() =>
  (props.board.history || []).filter((e) =>
    [timestamp(instant(e.date)), e.action, e.subject, ...e.details]
      .join(" ")
      .toLowerCase()
      .includes(query.value.toLowerCase()),
  ),
);
</script>
<template>
  <section class="sheet archive" role="dialog">
    <header>
      <strong><History />操作日志</strong
      ><button @click="emit('close')">关闭</button>
    </header>
    <SearchBar v-model="query" placeholder="搜索任务、项目、操作或日期" />
    <div class="scroll grow">
      <div v-for="e in records" :key="e.id" class="event">
        <div class="flex">
          <b class="green grow">{{ e.action }}</b><small>{{
            timestamp(instant(e.date))
          }}</small>
        </div>
        <p>{{ e.subject }}</p>
        <small v-for="(s, i) in e.details" :key="i">{{ s }}</small>
      </div>
      <p v-if="!records.length">暂无记录</p>
    </div>
    <footer>
      <small class="grow">仅在本机保留最近 500 条记录</small
      ><button
        class="danger"
        :disabled="!board.history?.length"
        @click="emit('clear')"
      >
        清空日志
      </button>
    </footer>
  </section>
</template>
