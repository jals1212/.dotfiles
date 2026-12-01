// Sub-agents: live terminals whose `parent` is another terminal, shown as a tree.

import { div } from "gpui-kit";
import { h_flex } from "gpui-base";
import { run } from "herdr";
import { kidStatus, statusIcon } from "./status.js";
import { programIcon } from "./format.js";

// Live terminals by parent address, read once per render instead of once per node.
export function childIndex(all) {
  const kids = new Map();
  for (const k of all) {
    if (k.state !== "live" || !k.parent) continue;
    if (!kids.has(k.parent)) kids.set(k.parent, []);
    kids.get(k.parent).push(k);
  }
  return kids;
}

// Live sub-agents of `addr`, depth first, each with the tree lines in front of it.
export function tree(kids, addr, lead = []) {
  const mine = kids.get(addr) ?? [];
  return mine.flatMap((k, i) => {
    const last = i === mine.length - 1;
    return [
      { t: k, lines: [...lead, last ? "\u2514" : "\u251c"] },
      ...tree(kids, k.address, [...lead, last ? "" : "\u2502"]),
    ];
  });
}

// One sub-agent row; clicking it peeks at its terminal. `shown`: the focused agent's address.
export function subRow(t, s, shown, listed) {
  const k = s.t;
  const pic = programIcon(k.program, 14, t.foreground);
  const on = k.address === shown;
  return h_flex()
    .id(`sub-${k.address}`)
    .pl(39)
    .pr(8)
    .rounded(8)
    .h(26)
    .flex_none()
    .gap(0)
    .items_center()
    .text_size(12.5)
    .when(on, (el) => el.bg(t.raised))
    .hover((s) => s.bg(t.hover))
    .on_click(() => run("terminal.peek", { terminal: k.address }))
    .children(s.lines.map((l) => div().self_start().mt(-4).w(9).h(17).mr(4).flex_none()
      .when(Boolean(l), (el) => el.border_l(1.5).border_color(t.input))
      .when(l === "\u2514" || l === "\u251c", (el) => el.border_b(1.5).rounded_bl(6))))
    .when(Boolean(pic), (el) => el.child(div().mr(8).child(pic)))
    .child(div().flex_1().truncate().text_color(on ? t.foreground : t.muted).child(k.name || k.template || k.program?.name || k.address))
    .child(statusIcon(t, kidStatus(k, listed)));
}
