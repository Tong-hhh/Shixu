<script setup lang="ts">
import { storeToRefs } from "pinia";
import { usePlannerStore } from "../stores/planner";

const { ask } = storeToRefs(usePlannerStore());
const { accept } = usePlannerStore();
</script>
<template>
  <div class="veil" v-if="ask">
    <section role="alertdialog" class="sheet confirm">
      <strong>{{ ask.text }}</strong>
      <footer>
        <i class="grow" /><button @click="ask = undefined">取消</button
        ><button class="primary" @click="accept">确认</button>
      </footer>
    </section>
  </div>
</template>
