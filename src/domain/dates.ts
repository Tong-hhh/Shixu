// Swift Codable dates count seconds from 2001-01-01 UTC. UI times use Unix milliseconds.
export const epoch = 978307200;
export const stamp = (t: number) => t / 1000 - epoch;
export const instant = (s: number) => (s + epoch) * 1000;
export function uid() {
  if (crypto.randomUUID) return crypto.randomUUID().toUpperCase();
  // Some WebKit custom schemes expose getRandomValues without randomUUID.
  const bytes = crypto.getRandomValues(new Uint8Array(16));
  bytes[6] = (bytes[6] & 15) | 64;
  bytes[8] = (bytes[8] & 63) | 128;
  return Array.from(
    bytes,
    (b, i) =>
      ([4, 6, 8, 10].includes(i) ? "-" : "") + b.toString(16).padStart(2, "0"),
  )
    .join("")
    .toUpperCase();
}
export const colors = [
  "#7C70D3",
  "#328E9C",
  "#DF8C47",
  "#D66986",
  "#5785D6",
  "#5DA05A",
];
export const periods = ["凌晨", "上午", "下午", "晚上"];
export const pad = (n: number) => String(n).padStart(2, "0");
export const minute = 60000;
export const day = (t: number, n = 0) => {
  let d = new Date(t);
  return +new Date(d.getFullYear(), d.getMonth(), d.getDate() + n);
};
export const month = (t: number, n = 0) => {
  let d = new Date(t);
  return +new Date(d.getFullYear(), d.getMonth() + n, 1);
};
export const monday = (t: number) => day(t, -((new Date(t).getDay() + 6) % 7));
export const days = (t: number) => {
  let start = monday(month(t)),
    end = day(monday(day(month(t, 1), -1)), 7),
    list = [];
  for (let d = start; d < end; d = day(d, 1)) list.push(d);
  return list;
};
export const at = (d: number, h: number, m = 0) =>
  new Date(d).setHours(h, m, 0, 0);
export const hour = (t: number) => new Date(t).getHours();
export const period = (t: number) => Math.floor(hour(t) / 6);
export const boundary = (t: number) => at(t, period(t) * 6);
export const hm = (t: number) =>
  pad(hour(t)) + ":" + pad(new Date(t).getMinutes());
export const weekday = (t: number) =>
  "周" + "日一二三四五六"[new Date(t).getDay()];
export const ym = (t: number) =>
  new Date(t).getFullYear() + "年" + (new Date(t).getMonth() + 1) + "月";
export const full = (t: number) =>
  ym(t) + new Date(t).getDate() + "日 星期" + weekday(t)[1];
export const timestamp = (t: number) => {
  const d = new Date(t);
  return (
    d.getFullYear() +
    "-" +
    pad(d.getMonth() + 1) +
    "-" +
    pad(d.getDate()) +
    " " +
    hm(t) +
    ":" +
    pad(d.getSeconds())
  );
};
export const duration = (m: number) =>
  [
    m >= 60 ? Math.floor(m / 60) + " 小时" : "",
    m % 60 || !m ? (m % 60) + " 分钟" : "",
  ]
    .filter(Boolean)
    .join(" ");
export const zone = () => Intl.DateTimeFormat().resolvedOptions().timeZone;
export function suggested(now: number) {
  const first = Math.floor(now / minute) * minute + minute;
  return Math.min(
    day(first, 1) - minute,
    Math.ceil(first / (15 * minute)) * 15 * minute,
  );
}
