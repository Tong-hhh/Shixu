import type { Project } from "./project";
export interface Task {
  id: string;
  name: string;
  project?: string;
  minutes: number;
  lead: number;
  done: boolean;
  note: string;
  sample: boolean;
  // Swift Codable dates are seconds since 2001 UTC.
  start?: number;
  extraStarts?: number[];
  period?: number;
  periodTimeZoneID?: string;
}
export interface Activity {
  id: string;
  date: number;
  subject: string;
  action: string;
  details: string[];
}
export interface Board {
  projects: Project[];
  jobs: Task[];
  history?: Activity[];
}
// One occurrence in the UI, measured in Unix milliseconds.
export interface Entry {
  j: Task;
  t: number | null;
  end: number | null;
  i: number;
}
export type ScheduledEntry = Entry & { t: number; end: number };
export interface Alarm {
  at: number;
  title: string;
  body: string;
}
