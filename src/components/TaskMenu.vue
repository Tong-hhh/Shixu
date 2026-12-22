<script setup lang="ts">
import { storeToRefs } from "pinia";
import { usePlannerStore } from "../stores/planner";

const { menu } = storeToRefs(usePlannerStore());
const { move, task } = usePlannerStore();
</script>
<template>
  <div
    v-if="menu"
    class="catch"
    @click.self="menu = null"
    @contextmenu.prevent="menu = null"
  >
    <div class="menu" :style="{ top: menu.top + 'px', left: menu.left + 'px' }">
      <button @click="task(menu.e.j)">编辑任务</button
      ><template v-if="menu.e.t != null"
        ><button v-if="menu.e.j.period == null" @click="move(menu.e, true)">
          延后 15 分钟</button
        ><button @click="move(menu.e, false)">移到明天</button></template
      >
    </div>
  </div>
</template>
