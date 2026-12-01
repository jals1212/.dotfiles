// How the list is grouped (none, herdr space or Pi space) and, apart from that,
// whether it is ordered by priority. The header has a button for each: the group
// button opens a popup, the priority button toggles.

import { div, svg } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { shared, setShared, closeOverlay, props } from "herdr";
import { RANK, SECTION, SECTION_STATUS } from "./status.js";

export const GROUPS = [
  { id: "none", label: "No grouping", icon: "minus" },
  { id: "space", label: "Space", icon: "layers" },
  { id: "pispace", label: "Pi space", emoji: "\u{1FA90}" },
];
export const PRIORITY = { id: "priority", label: "By priority", icon: "clock" };

// Before grouping and order were apart, one `agents.sort` held both.
const LEGACY = { priority: ["none", true], grouped: ["space", false], pispace: ["pispace", false] };

// The current view: { group, priority }. Defaults to the old default, priority without groups.
export function viewOf() {
  const [group, priority] = LEGACY[shared("agents.sort")] ?? LEGACY.priority;
  const g = shared("agents.group");
  const p = shared("agents.priority");
  return {
    group: GROUPS.some((x) => x.id === g) ? g : group,
    priority: typeof p === "boolean" ? p : priority,
  };
}

export const groupOf = (view) => GROUPS.find((g) => g.id === view.group);
export const togglePriority = (view) => setShared("agents.priority", !view.priority);

// A menu icon: its emoji (the pi-spaces planet) or a workspace-chrome glyph.
export const sortIcon = (s, color) => s.emoji
  ? div().w(14).flex_none().text_size(12).flex().items_center().justify_center().child(s.emoji)
  : color ? svg(`mods/workspace-chrome/${s.icon}.svg`).size(14).flex_none().text_color(color)
  : svg(`mods/workspace-chrome/${s.icon}.svg`).size(14);

// The popup the header's group button opens.
export function groupMenu(t) {
  const view = viewOf();
  const title = (text) => div().px(8).pt(4).pb(6).text_size(11).text_color(t.dim).child(text);
  const item = (s, on, click) => h_flex()
    .id(`sort-${s.id}`)
    .h(31)
    .px(8)
    .gap(9)
    .rounded(7)
    .items_center()
    .text_color(t.foreground)
    .hover((el) => el.bg(t.hover))
    .on_click(click)
    .child(sortIcon(s, t.muted))
    .child(div().flex_1().child(s.label))
    .when(on, (el) => el.child(svg("mods/workspace-chrome/check.svg").size(14).flex_none().text_color(t.foreground)));
  return v_flex()
    .w_full()
    .p(5)
    .bg(t.popover)
    .text_size(12.8)
    .child(title("Group agents by"))
    .children(GROUPS.map((g) => item(g, g.id === view.group, () => {
      setShared("agents.group", g.id);
      closeOverlay(props().overlay);
    })));
}

// The list in display order: pinned first, then the rest, each kept in its group
// and, with priority on, the most urgent first inside the group.
// rankOf: an agent's urgency; since: when its state last changed; piSpaceOf: its Pi space.
export function sortAgents(list, view, { rankOf, since, piSpaceOf }) {
  const keyOf = groupKey(view, piSpaceOf);
  // Spaces keep their agents() order; Pi spaces go by name, agents without one last.
  const keys = [...new Set(list.map(keyOf))];
  if (view.group === "pispace") keys.sort((x, y) => !x - !y || x.localeCompare(y));
  const at = new Map(keys.map((k, i) => [k, i]));
  const byRank = (x, y) => rankOf(y) - rankOf(x) || since(y) - since(x) || y.seq - x.seq;
  // The sort is stable, so agents() order holds where nothing else decides.
  list = [...list].sort((x, y) => at.get(keyOf(x)) - at.get(keyOf(y)) || (view.priority ? byRank(x, y) : 0));
  const pinned = list.filter((a) => a.pinned);
  const rest = list.filter((a) => !a.pinned);
  return { pinned, rest, list: [...pinned, ...rest] };
}

const groupKey = (view, piSpaceOf) =>
  view.group === "space" ? (a) => a.space : view.group === "pispace" ? piSpaceOf : () => "";

// Groups in list order: spaces, Pi spaces, priority sections (no grouping, by
// priority) or one headless group (no grouping, default order). Sorting put each
// group's agents next to each other, so neighbours make a group.
export function groupAgents(pinned, rest, view, { rankOf, piSpaceOf }) {
  const groups = pinned.length ? [{ id: "pinned", label: "Pinned", status: null, members: pinned }] : [];
  for (const a of rest) {
    const r = rankOf(a) || RANK.idle;
    const g = view.group === "space" ? { id: `sp-${a.space}`, label: a.space_name || "", status: null }
      : view.group === "pispace" ? { id: `pi-${piSpaceOf(a)}`, label: piSpaceOf(a) || "No Pi space", status: null }
      : view.priority ? { id: `sec-${r}`, label: SECTION[r], status: SECTION_STATUS[r], section: true }
      : { id: "all", label: "", status: null, headless: true };
    if (groups.at(-1)?.id === g.id) groups.at(-1).members.push(a);
    else groups.push({ ...g, members: [a] });
  }
  return groups;
}
