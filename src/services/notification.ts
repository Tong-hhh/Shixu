import { invoke } from "@tauri-apps/api/core";
import { alarms } from "../domain";
import type { Board } from "../types/task";
import { native } from "./storage";
export async function remind(board: Board) {
  if (native) await invoke("reminders", { items: alarms(board.jobs) });
}
