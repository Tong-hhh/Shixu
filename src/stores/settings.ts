import { ref } from "vue";
import { defineStore } from "pinia";
export const useSettingsStore = defineStore("settings", () => {
  const size = ref(Number(localStorage.getItem("size")) || 18);
  const monthly = ref(localStorage.getItem("monthly") === "true");
  function font(v: number) {
    size.value = v;
    localStorage.setItem("size", String(v));
  }
  function display(v: boolean) {
    monthly.value = v;
    localStorage.setItem("monthly", String(v));
  }
  return { size, monthly, font, display };
});
