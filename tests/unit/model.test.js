import { test } from "node:test";
import assert from "node:assert/strict";
import { readFileSync } from "node:fs";
import {
  alarms,
  at,
  day,
  days,
  describe,
  entries,
  example,
  hm,
  instant,
  minute,
  record,
  schedule,
  slot,
  stamp,
  suggested,
  times,
} from "../../src/domain/index.ts";
const fixture = JSON.parse(
  readFileSync(new URL("../fixtures/board.json", import.meta.url)),
);
const [flex, exact] = fixture.jobs;
const d = +new Date(2026, 11, 17);
test("Swift JSON retains absolute appointments and local periods", () => {
  assert.deepEqual(times(flex), [at(d, 6), day(d, 1)]);
  assert.deepEqual(times(exact), [1797469200000, 1797476400000]);
  assert.deepEqual(
    times({ ...flex, periodTimeZoneID: "GMT+0800" }),
    times(flex),
  );
  assert.equal(fixture.projects[0].id, flex.project);
  assert.equal(fixture.history[0].subject, flex.name);
  assert.equal(fixture.projects[1].longTerm.month.year, 2027);
  const pair = schedule(flex, times(flex), true, day(d, 2));
  assert.deepEqual(times(pair), times(flex));
  assert.equal(instant(stamp(d)), d);
});
test("minute and period boundaries, retention, duplicates and cancellation", () => {
  const n = at(d, 10, 10);
  assert.equal(suggested(at(d, 23, 58)), at(d, 23, 59));
  assert.equal(suggested(at(d, 23, 59)), day(d, 1));
  assert.deepEqual(times(schedule(exact, [n], true, n)), [at(d, 6)]);
  assert.throws(() => schedule(exact, [n], false, n));
  assert.throws(() => schedule(exact, [d], true, n));
  assert.throws(() => schedule(exact, [at(d, 12), at(d, 13)], true, n));
  assert.throws(() => schedule(exact, [at(d, 12), at(d, 12) + 900], false, n));
  const j = schedule(exact, [at(d, 13), at(d, 12)], false, n);
  assert.equal(alarms([j], n)[0].at, at(d, 11, 45));
  assert.equal(alarms([j], at(d, 11, 45)).length, 1);
  assert.equal(alarms([{ ...j, done: true }], n).length, 0);
  assert.equal(schedule(j, []).lead, -1);
  assert.equal(entries([j]).length, 2);
  assert.equal(describe(j).split("、").length, 2);
});
test("quarter-hour gaps consider all fixed occurrences, not periods or completed jobs", () => {
  const j = schedule(exact, [at(d, 9), at(d, 11)], false, d);
  assert.equal(slot([j, flex], d, 75, null, d), at(d, 9, 45));
  assert.equal(slot([j, flex], d, 76, null, d), at(d, 11, 45));
  assert.equal(slot([j], d, 35, j.id, d), at(d, 9));
  assert.equal(
    slot([{ ...j, done: true }], d, 35, null, at(d, 9, 1)),
    at(d, 9, 15),
  );
  assert.equal(slot([], d, 15, null, at(d, 20, 55)), null);
  assert.equal(slot([], d, 720, null, d), at(d, 9));
});
test("history keeps labels and changes without private note contents", () => {
  const b = example(d);
  const next = {
    ...b,
    jobs: b.jobs.map((j, i) =>
      i ? j : { ...j, note: "private", done: false },
    ),
  };
  const saved = record(b, next);
  assert.ok(saved.history[0].subject.includes(b.projects[0].name));
  assert.equal(saved.history[0].action, "取消完成");
  assert.ok(!JSON.stringify(saved.history).includes("private"));
  assert.equal(
    record({ ...b, history: Array(500).fill({}) }, next).history.length,
    500,
  );
});
test("calendar rows start on Monday and end on Sunday across DST", () => {
  for (let m = 0; m < 12; m++) {
    const dates = days(+new Date(2026, m, 1));
    assert.equal(new Date(dates[0]).getDay(), 1);
    assert.equal(new Date(dates.at(-1)).getDay(), 0);
    assert.equal(dates.length % 7, 0);
    assert.ok(dates.every((t) => hm(t) === "00:00"));
  }
});
test("only next 60 reminders scheduled", () => {
  const js = Array.from({ length: 70 }, (_, i) => ({
    ...exact,
    start: stamp(d + (i + 1) * minute),
    extraStarts: [],
    lead: 0,
  }));
  assert.equal(alarms(js, d).length, 60);
});
