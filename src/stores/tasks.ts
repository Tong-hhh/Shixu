import { computed, ref } from "vue";
import { defineStore, storeToRefs } from "pinia";
import {
  day,
  days,
  month,
  monday,
  entries,
  full,
  periods,
  period,
  scheduled,
} from "../domain";
import type { Entry, ScheduledEntry } from "../types/task";
import { useBoardStore } from "./board";
import { useSettingsStore } from "./settings";
export const useTasksStore = defineStore("tasks", () => {
  const { board } = storeToRefs(useBoardStore());
  const { monthly } = storeToRefs(useSettingsStore());
  const page = ref("date"),
    query = ref(""),
    now = ref(Date.now()),
    date = ref(day(now.value)),
    view = ref(month(now.value));
  const today = computed(() => day(now.value)),
    week = computed(() =>
      Array.from({ length: 7 }, (_, i) => day(monday(date.value), i)),
    );
  const all = computed(() => entries(board.value.jobs));
  function fits(e: Entry, p: string, d = today.value) {
    switch (p) {
      case "date":
        return e.t != null && day(e.t) === d;
      case "future":
        return (
          e.t != null && e.t >= day(today.value, 1) && e.t < day(today.value, 8)
        );
      case "unscheduled":
        return e.t == null;
      case "all":
        return true;
      default:
        return e.j.project === p;
    }
  }
  function count(p: string, d?: number) {
    return new Set(
      all.value.filter((e) => !e.j.done && fits(e, p, d)).map((e) => e.j.id),
    ).size;
  }
  const inMonth = computed(() => page.value === "all" && monthly.value);
  const match = (text: string) =>
    text.toLocaleLowerCase().includes(query.value.trim().toLocaleLowerCase());
  const visible = computed(() =>
    all.value.filter(
      (e) =>
        fits(e, page.value, date.value) && match(e.j.name + " " + e.j.note),
    ),
  );
  const groups = computed(() => {
    const map = new Map<string, Entry[]>();
    for (const e of visible.value) {
      const key =
        e.t == null
          ? "未排期"
          : page.value === "date"
            ? periods[period(e.t)]
            : full(e.t);
      if (!map.has(key)) map.set(key, []);
      map.get(key)!.push(e);
    }
    return map;
  });
  const cells = computed(() => {
    const map = new Map<number, ScheduledEntry[]>();
    for (const e of visible.value) {
      if (!scheduled(e)) continue;
      const key = day(e.t);
      if (!map.has(key)) map.set(key, []);
      map.get(key)!.push(e);
    }
    return days(view.value).map((d) => ({ d, list: map.get(d) || [] }));
  });
  const stats = computed(() => {
    const unique = [...new Set(visible.value.map((e) => e.j))];
    return {
      total: unique.length,
      done: unique.filter((j) => j.done).length,
      left: visible.value.reduce((n, e) => n + (e.j.done ? 0 : e.j.minutes), 0),
    };
  });

  return {
    page,
    query,
    now,
    date,
    view,
    today,
    week,
    count,
    inMonth,
    match,
    visible,
    groups,
    cells,
    stats,
  };
});
