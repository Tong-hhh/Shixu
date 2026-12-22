<script setup lang="ts">
import { Search } from "lucide-vue-next";
import { ref } from "vue";

const query = defineModel<string>({ required: true });
defineProps<{ placeholder: string }>();
const input = ref<HTMLInputElement>();
defineExpose({ focus: () => input.value?.focus() });
</script>
<template>
  <label class="search flex"
    ><Search /><input
      type="search"
      ref="input"
      v-model="query"
      :placeholder="placeholder"
  /></label>
</template>
