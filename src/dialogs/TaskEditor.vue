<script setup lang="ts">
import { ref } from "vue";
import EditorShell from "./EditorShell.vue";
import type { Board } from "../types/task";
import type { Task } from "../types/task";
import { computed, watch } from "vue";
import DatePicker from "../components/DatePicker.vue";
import { CalendarDays, PlusCircle, MinusCircle } from "lucide-vue-next";
import {
  periods,
  period,
  boundary,
  at,
  hour,
  hm,
  full,
  minute,
  day,
  entries,
  times,
  schedule,
  slot,
  suggested,
  scheduled,
} from "../domain";

const props = defineProps<{ item: Task; board: Board; busy: boolean }>();
const emit = defineEmits<{ close: []; remove: []; save: [item: Task] }>();
const initial = props.item;
const item = ref<Task>(JSON.parse(JSON.stringify(initial)));
const exists = props.board.jobs.some((i) => i.id === initial.id);

const title = (exists ? "编辑" : "新建") + "任务";
const now = Date.now(),
  mode = ref(initial.start == null ? 0 : initial.period != null ? 2 : 1);
const exact = ref(initial.start == null ? [suggested(now)] : times(initial));
const flexible = ref(mode.value === 2 ? times(initial) : []);
const dates = computed(() => (mode.value === 2 ? flexible.value : exact.value));
const picker = ref<{ t: number; i: number } | null>(null),
  message = ref("");
const hours = computed(() => Math.floor(item.value.minutes / 60));
watch(mode, (m) => {
  message.value = "";
  if (m === 2 && !flexible.value.length)
    flexible.value = [
      ...new Set(exact.value.map((t) => boundary(Math.max(t, Date.now())))),
    ];
});
const warning = computed(() => {
  if (!mode.value) return "";
  const ts = dates.value;
  const notes = [];
  if (
    item.value.lead >= 0 &&
    ts.some((t) => t - item.value.lead * minute <= now)
  )
    notes.push("已过提醒时间的安排不会发送通知。");
  if (mode.value === 1) {
    const len = item.value.minutes * minute;
    if (ts.some((t, i) => i && ts[i - 1] + len > t))
      notes.push("部分安排的时间重叠，仍可保存。");
    const conflict = entries(
      props.board.jobs.filter(
        (j) =>
          !j.done && j.id !== initial.id && j.period == null && j.start != null,
      ),
    )
      .filter(scheduled)
      .find((e) => ts.some((t) => t < e.end && t + len > e.t));
    if (conflict && !initial.done)
      notes.push("与「" + conflict.j.name + "」时间重叠，仍可保存。");
  }
  return notes.join(" ");
});
function choose(t: number, index: number) {
  picker.value = null;
  const list = dates.value.slice();
  if (mode.value === 2)
    t = at(t, index < list.length ? period(list[index]) * 6 : period(t) * 6);
  list[index] = t;
  apply(list);
}
function apply(list: number[]) {
  try {
    schedule(initial, list, mode.value === 2);
    dates.value.splice(0, dates.value.length, ...list.sort((a, b) => a - b));
    message.value = "";
  } catch (e) {
    message.value = e instanceof Error ? e.message : String(e);
  }
}
function add() {
  const last = dates.value.at(-1)!;
  if (mode.value === 2)
    choose(
      Math.max(boundary(Date.now()), at(last, hour(last) + 6)),
      dates.value.length,
    );
  else
    picker.value = {
      i: dates.value.length,
      t: Math.max(
        suggested(Date.now()),
        last + Math.max(60, item.value.minutes) * minute,
      ),
    };
}
function gap() {
  const t = slot(
    props.board.jobs,
    exact.value[0],
    item.value.minutes,
    initial.id,
  );
  message.value = t
    ? "建议从 " + hm(t) + " 开始，保存后生效"
    : "当天 09:00 至 21:00 没有足够的空档";
  if (t) exact.value = [t];
}
defineExpose({
  closeCalendar() {
    if (!picker.value) return false;
    picker.value = null;
    return true;
  },
});
function submit() {
  if (!item.value.name.trim() || picker.value) return;
  let saved = { ...item.value, name: item.value.name.trim(), sample: false };
  if (!saved.project) delete saved.project;
  try {
    saved = schedule(saved, mode.value ? dates.value : [], mode.value === 2);
  } catch (e) {
    message.value = e instanceof Error ? e.message : String(e);
    return;
  }

  emit("save", saved);
}
</script>
<template>
  <EditorShell
    v-model="item.name"
    :title="title"
    :busy="busy"
    :exists="exists"
    @submit="submit"
    @close="emit('close')"
    @remove="emit('remove')"
  >
    <div class="field">
      <span>所属项目</span
      ><select v-model="item.project">
        <option :value="undefined">无项目</option>
        <option
          v-for="p in board.projects.filter((p) => !p.longTerm)"
          :key="p.id"
          :value="p.id"
        >
          {{ p.name }}
        </option>
      </select>
    </div>
    <div class="field">
      <span>排期方式</span>
      <div class="segment">
        <button
          v-for="(text, i) in ['不设时间', '具体时间', '只选时段']"
          type="button"
          :key="i"
          :class="{ on: mode === i }"
          @click="mode = i"
        >
          {{ text }}
        </button>
      </div>
    </div>
    <div class="field" v-if="mode">
      <span>{{ mode === 1 ? "开始时间" : "执行时段" }}</span>
      <div>
        <div class="timelist">
          <div class="flex" v-for="(t, i) in dates" :key="t">
            <button type="button" class="tile" @click="picker = { t, i }">
              <CalendarDays />{{ full(t) }} {{ mode === 1 ? hm(t) : "" }}
            </button>
            <select
              v-if="mode === 2"
              :value="period(t)"
              @change="
                apply(
                  dates.map((v, k) =>
                    k === i
                      ? at(t, +($event.target as HTMLSelectElement).value * 6)
                      : v,
                  ),
                );
                ($event.target as HTMLSelectElement).value = String(period(t));
              "
            >
              <option
                v-for="(p, k) in periods"
                :value="k"
                :key="k"
                :disabled="
                  at(t, (k + 1) * 6) <= now ||
                  (k !== period(t) && dates.includes(at(t, k * 6)))
                "
              >
                {{ p }}
              </option>
            </select>
            <button
              v-if="dates.length > 1"
              type="button"
              aria-label="移除安排"
              @click="dates.splice(i, 1)"
            >
              <MinusCircle />
            </button>
          </div>
        </div>
        <button type="button" class="green" @click="add">
          <PlusCircle />{{ mode === 2 ? "添加时段" : "添加时间" }}
        </button>
      </div>
    </div>
    <div class="field">
      <span>{{ mode && dates.length > 1 ? "每次耗时" : "预计耗时" }}</span>
      <div class="flex">
        <select
          :value="hours"
          @change="
            item.minutes = Math.min(
              720,
              Math.max(
                5,
                +($event.target as HTMLSelectElement).value * 60 +
                  (item.minutes % 60),
              ),
            )
          "
        >
          <option v-for="h in 13" :key="h" :value="h - 1">
            {{ h - 1 }} 小时
          </option>
        </select>
        <select
          :value="item.minutes % 60"
          :disabled="hours === 12"
          @change="
            item.minutes =
              hours * 60 + +($event.target as HTMLSelectElement).value
          "
        >
          <option
            v-for="m in 12"
            :key="m"
            :value="(m - 1) * 5"
            :disabled="!hours && m === 1"
          >
            {{ (m - 1) * 5 }} 分钟
          </option>
        </select>
        <button
          type="button"
          v-if="mode === 1 && dates.length === 1"
          class="green"
          :disabled="day(dates[0]) < day(now)"
          @click="gap"
        >
          查找当天空档
        </button>
      </div>
    </div>
    <div v-if="mode" class="field">
      <span>系统提醒</span
      ><select v-model="item.lead">
        <option
          v-for="n in [...new Set([-1, 0, 5, 10, 15, 30, 60, item.lead])]"
          :value="n"
          :key="n"
        >
          {{
            n < 0
              ? "不提醒"
              : n
                ? "提前 " + n + " 分钟"
                : mode === 2
                  ? "时段开始时"
                  : "每次开始时"
          }}
        </option>
      </select>
    </div>
    <small v-if="!mode">任务将列在「未排期」中，之后可随时安排时间。</small>
    <small v-else-if="dates.length > 1"
      >共 {{ dates.length }} 次安排，勾选一次即全部完成。</small
    >
    <small v-else-if="mode === 2"
      >时段 {{ hm(dates[0]) }} – {{ hm(at(dates[0], hour(dates[0]) + 6)) }} ·
      不占用具体时间空档</small
    >
    <small class="orange" v-if="warning">{{ warning }}</small>
    <small class="orange" v-if="message">{{ message }}</small>
    <textarea v-model="item.note" placeholder="备注" rows="3"></textarea>
  </EditorShell>
  <DatePicker
    v-if="picker"
    :value="picker.t"
    restricted
    :time="mode === 1"
    @close="picker = null"
    @choose="choose($event, picker!.i)"
  />
</template>
