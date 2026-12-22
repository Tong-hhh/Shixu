import { defineStore } from "pinia";
import { ref, shallowRef } from "vue";
import { entries, example, record } from "../domain";
import { storage, ready } from "../services/storage";
import { snapshots } from "../services/backup";
import { remind } from "../services/notification";
import type { Board } from "../types/task";

// Only publish a new board after the complete document has been saved.
export const useBoardStore = defineStore("board", () => {
  const board = shallowRef<Board>({ jobs: [], projects: [] });
  const loaded = ref(false),
    frequency = ref(3600),
    busy = ref(false),
    error = ref(""),
    backupError = ref(""),
    alertError = ref("");
  async function backup() {
    try {
      await snapshots.check();
      backupError.value = "";
    } catch (e) {
      backupError.value = "自动备份失败 " + e;
    }
  }
  let alertQueue: Promise<unknown> = Promise.resolve();
  function sync() {
    alertQueue = alertQueue
      .then(() => remind(board.value))
      .then(() => (alertError.value = ""))
      .catch((e) => (alertError.value = String(e)));
  }
  async function changeFrequency(value: number) {
    try {
      await snapshots.setFrequency(value);
      frequency.value = value;
      await backup();
    } catch (e) {
      error.value = String(e);
    }
  }
  function commit(newBoard: Board, action?: string) {
    return persist(record(board.value, newBoard, action));
  }
  function clearHistory() {
    return persist({ ...board.value, history: [] });
  }
  async function persist(result: Board) {
    if (busy.value) return false;
    busy.value = true;
    try {
      await storage("save", result);
      board.value = result;
      sync();
      await backup();
      return true;
    } catch (e) {
      error.value = "保存失败，已保留原数据。" + e;
      return false;
    } finally {
      busy.value = false;
    }
  }

  async function load() {
    try {
      const result = await storage("load");
      frequency.value = result.frequency;
      const b = result.board || example(Date.now());
      entries(b.jobs);
      if (!result.board) await storage("save", b);
      board.value = b;
      loaded.value = true;
      sync();
      await backup();
      await ready();
    } catch (e) {
      error.value = "无法载入任务，已停止写入。" + e;
    }
  }
  function restore(b: Board) {
    board.value = b;
    sync();
    backup();
  }
  return {
    board,
    loaded,
    frequency,
    busy,
    error,
    backupError,
    alertError,
    load,
    commit,
    clearHistory,
    restore,
    backup,
    sync,
    changeFrequency,
  };
});
