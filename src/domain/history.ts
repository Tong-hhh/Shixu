import type { Task, Board, Activity } from "../types/task.ts";
import type { Project } from "../types/project.ts";
import { times } from "./scheduler.ts";
import {
  timestamp,
  uid,
  stamp,
  period,
  periods,
  hm,
  duration,
} from "./dates.ts";
export function describe(j: Task) {
  return (
    times(j)
      .map(
        (t) =>
          timestamp(t).slice(0, 10) +
          " " +
          (j.period == null ? hm(t) : periods[period(t)]),
      )
      .join("、") || "未排期"
  );
}
export function plan(p: Project) {
  const m = p.longTerm?.month;
  return m
    ? m.year + "年" + m.month + "月"
    : p.longTerm
      ? "长期项目（未指定月份）"
      : "普通项目";
}
export function record(before: Board, after: Board, override?: string): Board {
  const log: Activity[] = [];
  function add(action: string, subject: string, details: string[]) {
    log.push({
      id: uid(),
      date: stamp(Date.now()),
      action: override || action,
      subject,
      details,
    });
  }
  function subject(b: Board, j: Task) {
    return [b.projects.find((p) => p.id === j.project)?.name, j.name]
      .filter(Boolean)
      .join(" · ");
  }
  const reminder = (n: number) =>
    n < 0 ? "不提醒" : n ? "提前 " + n + " 分钟" : "开始时";
  for (const key of ["projects", "jobs"] as const) {
    const project = key === "projects",
      noun = project ? "项目" : "任务";
    const old = new Map<string, Task | Project>(
      before[key].map((x) => [x.id, x]),
    );
    for (const j of after[key]) {
      const prev = old.get(j.id),
        title = "hue" in j ? j.name : subject(after, j);
      old.delete(j.id);
      if (!prev) {
        add("新建" + noun, title, ["hue" in j ? plan(j) : describe(j)]);
        continue;
      }
      if (prev === j) continue;
      let kind = "编辑" + noun,
        lines: string[] = [];
      const diff = (label: string, a: string, b: string) => {
        if (a !== b) lines.push(label + a + " → " + b);
      };
      if ("hue" in j && "hue" in prev) {
        diff("名称　", prev.name, j.name);
        diff("", plan(prev), plan(j));
        if (prev.hue !== j.hue) lines.push("更改了项目颜色");
      } else if ("minutes" in j && "minutes" in prev) {
        diff("", subject(before, prev), title);
        if (describe(prev) !== describe(j)) {
          kind = "调整排期";
          diff("", describe(prev), describe(j));
        }
        diff("时长　", duration(prev.minutes), duration(j.minutes));
        diff("提醒　", reminder(prev.lead), reminder(j.lead));
        if (prev.note !== j.note) lines.push("更新了备注");
        if (prev.done !== j.done) {
          kind = j.done ? "完成任务" : "取消完成";
          lines.push(describe(j));
        }
      }
      if (lines.length) add(kind, title, lines);
    }
    for (const j of old.values())
      add("删除" + noun, "hue" in j ? j.name : subject(before, j), [
        "hue" in j ? plan(j) : describe(j),
      ]);
  }
  return {
    ...after,
    history: [...log, ...(before.history || [])].slice(0, 500),
  };
}
