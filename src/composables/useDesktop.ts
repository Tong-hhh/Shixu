import { onMounted, onUnmounted } from "vue";
import { zone, day } from "../domain";
import { useBoardStore } from "../stores/board";
import { usePlannerStore } from "../stores/planner";
import { useTasksStore } from "../stores/tasks";

export function useDesktop(
  focusSearch: () => void,
  closeCalendar: () => boolean | undefined,
) {
  const data = useBoardStore();
  const planner = usePlannerStore();
  const tasks = useTasksStore();
  let timer: ReturnType<typeof setInterval> | undefined;
  let lastZone = zone();
  function keydown(e: KeyboardEvent) {
    if (e.key === "Escape") {
      if (planner.ask) planner.ask = undefined;
      else if (planner.menu) planner.menu = null;
      else if (!closeCalendar()) planner.dialog = "";
      return;
    }
    if (
      !data.loaded ||
      planner.dialog ||
      planner.ask ||
      !(e.ctrlKey || e.metaKey)
    )
      return;
    if (e.key.toLowerCase() === "n") {
      e.preventDefault();
      planner.create();
    }
    if (e.key.toLowerCase() === "f") {
      e.preventDefault();
      focusSearch();
    }
  }
  function tick() {
    const previous = tasks.today,
      n = Date.now(),
      tz = zone();
    tasks.now = n;
    if (previous !== day(n) || tz !== lastZone) {
      if (tasks.date === previous) tasks.date = day(n);
      if (tz !== lastZone) {
        lastZone = tz;
        data.board = { ...data.board };
      }
      data.sync();
    }
    data.backup();
  }
  onMounted(() => {
    window.addEventListener("keydown", keydown);
    timer = setInterval(() => {
      if (data.loaded) tick();
    }, 30000);
    data.load();
  });
  onUnmounted(() => {
    clearInterval(timer);
    window.removeEventListener("keydown", keydown);
  });
}
