// Agent states: how urgent each one is and the icon that shows it.

import { div, svg } from "gpui-kit";

export const RANK = { blocked: 4, done: 3, working: 2, idle: 1 };
export const SECTION = { 4: "Needs you", 3: "Done", 2: "Working", 1: "Idle" };
export const SECTION_STATUS = { 4: "blocked", 3: "done", 2: "working" };

// A sub-agent without a pane isn't in agents(): its raw word, error counting as
// blocked. It's never done: it reports to its parent, and the parent's done is the news.
export const kidStatus = (k, listed) => {
  const s = listed.get(k.address) ?? k.status;
  return s === "error" ? "blocked" : s === "done" ? "idle" : s;
};

// The most urgent of some states, or null.
export const topStatus = (statuses) => statuses.reduce((m, s) => ((RANK[s] ?? 0) > (RANK[m] ?? 0) ? s : m), null);

// Lucide icons in the state's color: spinner working, check done, moon idle, alert needs you.
export function statusIcon(t, status) {
  const icon = (path, color) => svg(path).size(13).mx(0.5).flex_none().text_color(color);
  if (status === "working") return svg("mods/workspace-chrome/spinner.svg").size(12).mx(1).flex_none().text_color(t.working).spin(900);
  if (status === "blocked") return icon("mods/jals1212/icons/triangle-alert.svg", t.blocked);
  if (status === "done") return icon("mods/workspace-chrome/circle-check.svg", t.done ?? t.foreground);
  if (status === "idle") return icon("mods/jals1212/icons/moon.svg", t.idle ?? t.dim);
  return div().size(7).mx(3).flex_none();
}
