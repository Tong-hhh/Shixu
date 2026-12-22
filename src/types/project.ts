export interface YearMonth {
  year: number;
  month: number;
}
export interface Project {
  id: string;
  name: string;
  sample: boolean;
  hue: number;
  longTerm?: { month?: YearMonth };
}
