import { computed } from "vue";
import { defineStore } from "pinia";
import { colors } from "../domain";
import { useBoardStore } from "./board";
import type { Task } from "../types/task";
export const useProjectsStore = defineStore("projects", () => {
  const data = useBoardStore();
  const regular = computed(() =>
    data.board.projects.filter((p) => !p.longTerm),
  );
  const long = computed(() => data.board.projects.filter((p) => p.longTerm));
  const index = computed(
    () => new Map(data.board.projects.map((p) => [p.id, p])),
  );
  function tint(j: Task) {
    const p = j.project && index.value.get(j.project);
    return p ? colors[p.hue] : "#72807E";
  }
  return { regular, long, index, tint };
});
