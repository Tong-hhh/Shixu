import type { Board } from "../types/task.ts";
import { uid, stamp, day, at } from "./dates.ts";
export function example(now: number): Board {
  const projects = ["官网改版", "客户跟进", "个人学习"].map((name, hue) => ({
    id: uid(),
    name,
    hue,
    sample: true,
  }));
  const rows: [string, number, number, number, number, number?][] = [
    ["整理首页设计反馈", 0, 9, 0, 30],
    ["确认客户需求清单", 1, 10, 0, 45],
    ["调整产品页布局", 0, 14, 0, 90],
    ["准备新版报价方案", 1, 16, 30, 60],
    ["阅读 SwiftUI 文档", 2, 20, 0, 30],
    ["梳理上线检查清单", 0, 10, 0, 45, 1],
  ];
  const jobs = rows.map(([name, p, h, m, minutes, n], i) => ({
    id: uid(),
    name,
    project: projects[p].id,
    start: stamp(at(day(now, n), h, m)),
    minutes,
    lead: -1,
    done: i < 2,
    note: "",
    sample: true,
  }));
  return { projects, jobs };
}
