import type { Task, Entry, ScheduledEntry, Alarm } from "../types/task.ts";
import {
  minute,
  stamp,
  instant,
  at,
  period,
  periods,
  boundary,
  zone,
  hour,
  duration,
  timestamp,
  hm,
} from "./dates.ts";
export function scheduled(e: Entry): e is ScheduledEntry {
  return e.t != null && e.end != null;
}
const formats = new Map<string, Intl.DateTimeFormat>();
function source(t: number, z: string) {
  const fixed = /^GMT([+-])(\d\d):?(\d\d)$/.exec(z);
  if (fixed) {
    t +=
      (fixed[1] == "+" ? 1 : -1) *
      (Number(fixed[2]) * 60 + Number(fixed[3])) *
      minute;
    z = "UTC";
  }
  if (!formats.has(z))
    formats.set(
      z,
      new Intl.DateTimeFormat("en-GB", {
        timeZone: z,
        year: "numeric",
        month: "numeric",
        day: "numeric",
        hour: "numeric",
        hourCycle: "h23",
      }),
    );
  const parts = formats.get(z)!.formatToParts(t);
  return Object.fromEntries(parts.map((p) => [p.type, Number(p.value)]));
}
export function times(j: Task): number[] {
  if (j.start == null) return [];
  let list = [j.start, ...(j.extraStarts || [])].map(instant);
  if (j.period == null) return list;
  const firstPeriod = j.period;
  let z = j.periodTimeZoneID;
  if (!z && list.length > 1 && at(list[0], j.period) !== list[0]) {
    let offset = j.period * 60 - ((((list[0] / minute) % 1440) + 1440) % 1440);
    if (offset < -720) offset += 1440;
    if (offset > 840) offset -= 1440;
    list = list.map((t) => t + offset * minute);
    z = "UTC";
  }
  return list.map((t, i) => {
    if (!z) return i ? boundary(t) : at(t, firstPeriod);
    const p = source(t, z);
    return +new Date(
      p.year,
      p.month - 1,
      p.day,
      i ? Math.floor(p.hour / 6) * 6 : firstPeriod,
    );
  });
}
export function schedule(
  original: Task,
  dates: number[],
  flex = false,
  now = Date.now(),
) {
  const old = flex === (original.period != null) ? times(original) : [];
  const sorted = dates
    .map((d) => (flex ? boundary(d) : Math.floor(d / minute) * minute))
    .sort((a, b) => a - b);
  if (new Set(sorted).size !== sorted.length)
    throw Error("该时间已有同一任务的安排，请选择其他时间。");
  if (
    sorted.some(
      (t) =>
        !Number.isFinite(t) ||
        (!old.includes(t) && (flex ? at(t, hour(t) + 6) : t) <= now),
    )
  )
    throw Error("有新选的时间已过，请重新选择。");
  const j = { ...original };
  for (const key of [
    "start",
    "extraStarts",
    "period",
    "periodTimeZoneID",
  ] as const)
    delete j[key];
  if (!sorted.length) {
    j.lead = -1;
    return j;
  }
  j.start = stamp(sorted[0]);
  if (sorted.length > 1) j.extraStarts = sorted.slice(1).map(stamp);
  if (flex) {
    j.period = period(sorted[0]) * 6;
    j.periodTimeZoneID = zone();
  }
  return j;
}
export function entries(jobs: Task[]): Entry[] {
  return jobs
    .flatMap((j) =>
      (j.start == null ? [null] : times(j)).map((t, i) => ({
        j,
        t,
        i,
        end:
          t == null
            ? null
            : j.period != null
              ? at(t, hour(t) + 6)
              : t + j.minutes * minute,
      })),
    )
    .sort((a, b) => (a.t ?? -Infinity) - (b.t ?? -Infinity));
}
export function slot(
  jobs: Task[],
  d: number,
  minutes: number,
  skip?: string,
  now = Date.now(),
) {
  const round = (t: number) => Math.ceil(t / (15 * minute)) * 15 * minute;
  let t = round(Math.max(now + 1, at(d, 9)));
  for (const e of entries(
    jobs.filter(
      (j) => !j.done && j.period == null && j.id !== skip && j.start != null,
    ),
  )) {
    if (!scheduled(e)) continue;
    if (t + minutes * minute <= e.t) break;
    t = Math.max(t, round(e.end));
  }
  return t + minutes * minute <= at(d, 21) ? t : null;
}
export function alarms(jobs: Task[], now = Date.now()): Alarm[] {
  return entries(jobs.filter((j) => !j.done && j.lead >= 0 && j.start != null))
    .filter(scheduled)
    .map(({ j, t }) => ({
      at: Math.round(t - j.lead * minute),
      title: j.name,
      body:
        timestamp(t).slice(0, 10) +
        " " +
        (j.period != null ? periods[period(t)] : hm(t)) +
        " · 预计 " +
        duration(j.minutes),
    }))
    .filter((a) => a.at > now)
    .sort((a, b) => a.at - b.at)
    .slice(0, 60);
}
