<script setup lang="ts">
import { ref, computed, nextTick, onMounted } from "vue";
import { ChevronLeft, ChevronRight } from "lucide-vue-next";
import {
  month,
  days,
  day,
  hour,
  at,
  pad,
  full,
  ym,
  hm,
  weekday,
  minute,
} from "../domain";
const props = defineProps<{
  value: number;
  time?: boolean;
  restricted?: boolean;
}>();
const emit = defineEmits(["close", "choose"]);
const selected = ref(props.value),
  current = ref(month(props.value)),
  now = Date.now();
const first = Math.floor(now / minute) * minute + minute;
const valid = (t: number) =>
  !props.restricted || t >= (props.time ? first : day(now));
const blocked = (t: number) => !valid(props.time ? at(t, 23, 59) : day(t));
const list = computed(() => days(current.value));
const columns = ref<HTMLElement>();
function scroll() {
  nextTick(() =>
    columns.value
      ?.querySelectorAll(".chosen")
      .forEach((el) => el.scrollIntoView({ block: "center" })),
  );
}
onMounted(scroll);
function choose(d: number) {
  if (blocked(d)) return;
  const t = at(d, hour(selected.value), new Date(selected.value).getMinutes());
  selected.value = valid(t) ? t : first;
  current.value = month(d);
  scroll();
}
function pick(col: number, v: number) {
  let h = col ? hour(selected.value) : v,
    m = col ? v : new Date(selected.value).getMinutes();
  let t = at(selected.value, h, m);
  selected.value = valid(t) ? t : first;
  scroll();
}
function disabled(col: number, v: number) {
  const h = col ? hour(selected.value) : v,
    t = at(selected.value, h, col ? v : 59);
  return hour(t) !== h || !valid(t);
}
</script>
<template>
  <div
    class="veil"
    @click.self="emit('close')"
    @keydown.esc.stop="emit('close')"
  >
    <section role="dialog" class="sheet calendar">
      <header>
        <strong>{{ full(selected) }}</strong><b class="green" v-if="time">{{
          hm(selected)
        }}</b>
      </header>
      <div class="flex">
        <div class="dates">
          <div class="flex">
            <b class="grow">{{ ym(current) }}</b><button
              class="tile"
              aria-label="上个月"
              @click="current = month(current, -1)"
            >
              <ChevronLeft /></button
            ><button
              class="tile"
              aria-label="下个月"
              @click="current = month(current, 1)"
            >
              <ChevronRight />
            </button>
          </div>
          <div class="grid7">
            <small v-for="d in list.slice(0, 7)" :key="d">{{
              weekday(d)
            }}</small>
            <button
              v-for="d in list"
              :key="d"
              :disabled="blocked(d)"
              :class="{
                fade: month(d) !== current,
                selected: d === day(selected),
              }"
              @click="choose(d)"
            >
              {{ new Date(d).getDate() }}
            </button>
          </div>
        </div>
        <div v-if="time" class="columns" ref="columns">
          <div v-for="(n, c) in [24, 60]" :key="c">
            <b>{{ c ? "分" : "时" }}</b>
            <div class="wheel">
              <button
                v-for="v in n"
                :key="v"
                :class="{
                  chosen:
                    (c ? new Date(selected).getMinutes() : hour(selected)) ===
                    v - 1,
                }"
                :disabled="disabled(c, v - 1)"
                @click="pick(c, v - 1)"
              >
                {{ pad(v - 1) }}
              </button>
            </div>
          </div>
        </div>
      </div>
      <footer>
        <button :disabled="blocked(now)" @click="choose(now)">今天</button
        ><button @click="choose(day(now, 1))">明天</button
        ><i class="grow" /><button class="cancel" @click="emit('close')">
          取消</button
        ><button
          class="primary"
          :disabled="!valid(selected)"
          @click="emit('choose', selected)"
        >
          确定
        </button>
      </footer>
    </section>
  </div>
</template>
