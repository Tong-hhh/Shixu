import { ref, computed, shallowRef } from "vue";
import { defineStore, storeToRefs } from "pinia";
import {
  day,
  month,
  at,
  uid,
  suggested,
  stamp,
  times,
  schedule,
  minute,
  hour,
} from "../domain";
import type { Task, Entry, Board } from "../types/task";
import type { Project } from "../types/project";
import { useTasksStore } from "./tasks";
import { useBoardStore } from "./board";
import { useProjectsStore } from "./projects";
import {
  CalendarDays,
  CalendarClock,
  Inbox,
  Layers,
  Folder,
} from "lucide-vue-next";

export const usePlannerStore = defineStore("planner", () => {
  const data = useBoardStore();
  const { board, error } = storeToRefs(data);
  const { commit } = data;
  const { page, query, date, view, today, inMonth } =
    storeToRefs(useTasksStore());
  const { index } = storeToRefs(useProjectsStore());
  const current = computed(() => index.value.get(page.value));
  const dialog = ref<"" | "date" | "task" | "project" | "history" | "backup">(
    "",
  );
  const edit = shallowRef<Task | Project>();
  const ask = shallowRef<{ text: string; fn: () => unknown }>();
  const menu = shallowRef<{ e: Entry; top: number; left: number } | null>(null);
  const nav = computed(
    () =>
      [
        ["date", "每日计划", CalendarDays],
        ["future", "未来七天", CalendarClock],
        ["unscheduled", "未排期", Inbox],
        ["all", "全部任务", Layers],
        ["long", "长期项目", Folder],
      ] as const,
  );
  const title = computed(() =>
    page.value === "date"
      ? date.value === today.value
        ? "今天"
        : "日程"
      : current.value?.name || nav.value.find((n) => n[0] === page.value)?.[1],
  );
  function go(p: string, d = today.value, keep = false) {
    if (p === "date") date.value = day(d);
    page.value = p;
    if (!keep) query.value = "";
    dialog.value = "";
    menu.value = null;
  }
  function confirmAction(text: string, fn: () => unknown) {
    ask.value = { text, fn };
  }
  function accept() {
    const fn = ask.value?.fn;
    ask.value = undefined;
    fn?.();
  }

  function restore(b: Board) {
    data.restore(b);
    go("date");
  }
  function project(p?: Project) {
    edit.value = p || {
      id: uid(),
      name: "",
      sample: false,
      hue: board.value.projects.length % 6,
    };
    dialog.value = "project";
  }
  function task(j: Task) {
    menu.value = null;
    edit.value = j;
    dialog.value = "task";
  }
  function create() {
    if (page.value === "long")
      return project({
        id: uid(),
        name: "",
        sample: false,
        hue: board.value.projects.length % 6,
        longTerm: {},
      });
    const n = Date.now(),
      d =
        page.value === "date"
          ? date.value
          : page.value === "future"
            ? day(n, 1)
            : inMonth.value && month(n) !== view.value
              ? view.value
              : day(n);
    task({
      id: uid(),
      name: "",
      sample: false,
      done: false,
      note: "",
      minutes: 30,
      lead: -1,
      project: current.value?.id,
      start:
        page.value === "unscheduled"
          ? undefined
          : stamp(d <= day(n) ? suggested(n) : at(d, 9)),
    });
  }

  function updated<T extends { id: string }>(
    list: T[],
    item: T,
    remove: boolean,
  ) {
    if (remove) return list.filter((x) => x.id !== item.id);
    if (!list.some((x) => x.id === item.id)) return [...list, item];
    return list.map((x) => (x.id === item.id ? item : x));
  }
  async function put(item: Task | Project, remove = false, action?: string) {
    const b = { ...board.value };
    if ("hue" in item) {
      b.projects = updated(b.projects, item, remove);
      if (remove)
        b.jobs = b.jobs.map((j) =>
          j.project === item.id ? { ...j, project: undefined } : j,
        );
    } else b.jobs = updated(b.jobs, item, remove);
    if (!(await commit(b, action))) return;
    dialog.value = "";
    if ("hue" in item) go(item.longTerm ? "long" : remove ? "all" : item.id);
    else if (!remove) {
      const start = times(item)[0];
      if (start == null && ["date", "future"].includes(page.value))
        go("unscheduled");
      if (start != null && page.value === "unscheduled") go("date", start);
      if (start != null && inMonth.value) view.value = month(start);
    }
  }
  function remove() {
    const item = edit.value;
    if (!item) return;
    const p = dialog.value === "project";
    confirmAction(
      p ? "删除项目并保留其中的任务？" : "删除任务及其所有安排？",
      () => put(item, true),
    );
  }
  function clearSamples() {
    confirmAction(
      "删除示例任务和空的示例项目？你新建的任务及其项目都会保留。",
      async () => {
        const jobs = board.value.jobs.filter((j) => !j.sample),
          projects = board.value.projects.filter(
            (p) => !p.sample || jobs.some((j) => j.project === p.id),
          );
        if (await commit({ ...board.value, jobs, projects }, "清除示例数据"))
          go("date");
      },
    );
  }
  function toggle(j: Task) {
    const save = () => put({ ...j, done: !j.done });
    if (j.done) save();
    else
      confirmAction(
        "确认完成「" +
          j.name +
          "」？" +
          (j.extraStarts?.length
            ? "全部 " + times(j).length + " 次安排都会完成。"
            : "") +
          (j.lead >= 0 ? "后续提醒将取消。" : ""),
        save,
      );
  }
  function move(e: Entry, delay: boolean) {
    menu.value = null;
    if (e.t == null) return;
    const n = Date.now(),
      ts = times(e.j);
    ts[e.i] = delay
      ? Math.floor(Math.max(n, e.t) / minute) * minute + 15 * minute
      : at(day(n, 1), hour(e.t), new Date(e.t).getMinutes());
    try {
      put(
        schedule(e.j, ts, e.j.period != null),
        false,
        delay ? "延后 15 分钟" : "移到明天",
      );
    } catch (err) {
      error.value = err instanceof Error ? err.message : String(err);
    }
  }
  function openMenu(ev: MouseEvent, e: Entry) {
    const r = (ev.currentTarget as HTMLElement).getBoundingClientRect();
    menu.value = {
      e,
      top: Math.min(innerHeight - 152, r.bottom),
      left: Math.min(innerWidth - 178, r.right - 155),
    };
  }

  return {
    dialog,
    edit,
    menu,
    ask,
    current,
    nav,
    title,
    go,
    confirmAction,
    accept,
    restore,
    project,
    task,
    create,
    put,
    remove,
    clearSamples,
    toggle,
    move,
    openMenu,
  };
});
