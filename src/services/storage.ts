import { invoke, isTauri } from "@tauri-apps/api/core";
import type { Board } from "../types/task";
import { previewStorage } from "./preview";
export const native = isTauri();
export const ready = () => (native ? invoke("ready") : null);
export interface Operations {
  load: [null, { board: Board | null; frequency: number }];
  save: [Board, void];
  backup: [null, void];
  frequency: [number, void];
  manual: [null, string];
  list: [null, string[]];
  delete: [string, void];
  preview: [string, Board];
  restore: [string, Board];
}
export async function storage<K extends keyof Operations>(
  op: K,
  ...args: Operations[K][0] extends null ? [] : [Operations[K][0]]
): Promise<Operations[K][1]> {
  const data = args[0] ?? null;
  if (native) return invoke("storage", { op, data });
  return previewStorage(op, data) as Operations[K][1];
}
