<script setup lang="ts">
defineProps<{
  title: string;
  project?: boolean;
  busy: boolean;
  exists: boolean;
}>();
const name = defineModel<string>({ required: true });
const emit = defineEmits(["close", "submit", "remove"]);
const vFocus = { mounted: (el: HTMLInputElement) => el.focus() };
</script>
<template>
  <section class="sheet editor" role="dialog">
    <header>
      <strong>{{ title }}</strong>
    </header>
    <form @submit.prevent="emit('submit')" id="editor">
      <input
        class="name"
        v-model="name"
        :placeholder="project ? '项目名称' : '任务名称'"
        required
        v-focus
      />
      <slot />
    </form>
    <footer>
      <button v-if="exists" class="danger" @click="emit('remove')">
        删除{{ project ? "项目" : "任务" }}</button
      ><i class="grow" /><button @click="emit('close')">取消</button
      ><button class="primary" form="editor" :disabled="busy || !name.trim()">
        保存
      </button>
    </footer>
  </section>
</template>
