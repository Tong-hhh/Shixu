// Browser development uses a separate namespace and never touches desktop files.
import type { Board } from "../types/task";
import type { Operations } from "./storage";
import { uid } from "../domain";
export function previewStorage(op: keyof Operations, data: unknown): unknown {
  const read = <T>(key: string): T | null =>
    JSON.parse(localStorage.getItem("preview." + key) || "null");
  const write = (key: string, value: unknown) =>
    localStorage.setItem("preview." + key, JSON.stringify(value));
  const board = read<Board>("board");
  const snapshots = read<Record<string, Board>>("snapshots") || {};
  const name = String(data);
  function save(kind: string) {
    if (!board) throw Error("尚未载入数据");
    const id = Date.now() * 1000 + "_" + kind + "_" + uid() + ".json";
    snapshots[id] = { jobs: board.jobs, projects: board.projects };
    write("snapshots", snapshots);
    return id;
  }
  switch (op) {
    case "load":
      return { board, frequency: read<number>("frequency") ?? 3600 };
    case "save":
      return write("board", data);
    case "frequency":
      return write("frequency", data);
    case "manual":
      return save("manual");
    case "list":
      return Object.keys(snapshots).sort().reverse();
    case "preview":
      return snapshots[name];
    case "delete":
      delete snapshots[name];
      return write("snapshots", snapshots);
    case "restore":
      save("safety");
      const restored = { ...board, ...snapshots[name] };
      write("board", restored);
      return restored;
    case "backup":
      return;
  }
}
