import { storage } from "./storage";
export const snapshots = {
  list: () => storage("list"),
  create: () => storage("manual"),
  preview: (name: string) => storage("preview", name),
  remove: (name: string) => storage("delete", name),
  restore: (name: string) => storage("restore", name),
  check: () => storage("backup"),
  setFrequency: (seconds: number) => storage("frequency", seconds),
};
