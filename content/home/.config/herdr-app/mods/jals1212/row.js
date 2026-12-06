// One agent's row. Rows as in the old herdr config ([ui.sidebar.agents] rows):
// 1: state_icon, machine, workspace, tab  2: agent  3: $space  4: $summary  5: $summary2  6: $ci  7: $mox
// space/ci/mox come from the OSC 7501 child records of those ids (records.<id>.msg) when something
// reports them (space: the Pi space, by @jals1212/pi-spaces; ci: the ci-local run, by
// @jals1212/ci-local-pi; mox: the next scheduled cue, by pi-mox). summary/summary2 are terminal labels.

import { div, svg } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { run } from "herdr";
import { kidStatus, topStatus, statusIcon } from "./status.js";
import { duration, programIcon } from "./format.js";

// The $ci line's color from its mark: failed, passed or running.
const ciColor = (ci, t) => ci.includes("\u2717") ? "#f38ba8" : ci.includes("\u2713") ? "#a6e3a1" : ci.includes("\u29d7") ? "#f9e2af" : t.muted;

const toggle = (set, key) => (set.has(key) ? set.delete(key) : set.add(key));

// The rail's row: a number and the state.
export function railRow(t, a, i) {
  return h_flex()
    .id(`ag-${a.address}`)
    .h(26)
    .px(8)
    .flex_none()
    .items_center()
    .gap(4)
    .hover((s) => s.bg(t.hover))
    .on_click(() => run("pane.focus", { pane: a.pane }))
    .child(div().flex_1().min_w(0).whitespace_nowrap().text_right().text_color(t.muted).child(String(i + 1)))
    .child(h_flex().w(14).flex_none().items_center().justify_center().child(statusIcon(t, a.status)));
}

// The fold chevron; folded, the count too, colored by the most urgent one.
function fold(view, t, a, subs) {
  const top = topStatus(subs.map((s) => kidStatus(s.t, view.listed)));
  const open = !view.folded.has(a.address);
  return div()
    .id(`fold-${a.address}`)
    .h(18)
    .px(3)
    .gap(3)
    .flex()
    .items_center()
    .rounded(4)
    .text_size(11)
    .text_color(open ? t.dim : (t[top] ?? t.dim))
    .cursor_pointer()
    .hover((s) => s.bg(t.hover).text_color(t.foreground))
    .on_click((_e, cx) => {
      cx.stop_propagation();
      toggle(view.folded, a.address);
      cx.notify();
    })
    .child(svg(`mods/workspace-chrome/chevron-${open ? "down" : "right"}.svg`).size(11).flex_none())
    .when(!open, (el) => el.child(String(subs.length)));
}

// Shown on hover in place of the time.
function pinButton(view, t, a) {
  return div()
    .id(`pin-${a.address}`)
    .flex_none()
    .p(2)
    .rounded(4)
    .text_color(t.dim)
    .cursor_pointer()
    .hover((s) => s.bg(t.hover).text_color(t.foreground))
    .tooltip(a.pinned ? "Unpin" : "Pin to the top")
    .on_click((_e, cx) => {
      cx.stop_propagation();
      run("terminal.pin", { terminal: a.address, pinned: !a.pinned });
      // The row moves away from under the pointer, and no hover-out comes.
      view.hovered = null;
      cx.notify();
    })
    .child(svg(`mods/workspace-chrome/${a.pinned ? "pin-off" : "pin"}.svg`).size(13));
}

// view: the Agents view (folded, hovered, listed, since); ctx: { t, now, tabLabel, byPiSpace }.
export function agentRow(view, ctx, a, subs) {
  const { t, now, tabLabel, byPiSpace } = ctx;
  const pic = programIcon(a.program, 16, t.foreground);
  // An agent on another machine (`vps/t7`) says which.
  const machine = a.address.includes("/") ? a.address.split("/")[0] : null;
  const when = view.since(a);
  const idle = a.status === "idle" && !a.focused;
  const hovered = view.hovered === a.address;
  const tabName = tabLabel(a);
  const tags = view.tagsOf.get(a.address) ?? {};
  // Under a Pi space header the Pi space goes without saying.
  const piSpace = byPiSpace ? "" : tags.space ?? "";
  const summary = tags.summary ?? "";
  const summary2 = tags.summary2 ?? "";
  const ci = tags.ci ?? "";
  const mox = tags.mox ?? "";
  const line = (text, color) => div().min_w(0).truncate().text_size(12).text_color(color).child(text);
  return v_flex()
    .id(`ag-${a.address}`)
    .px(8)
    .py(5)
    .flex_none()
    .rounded(8)
    .gap(2)
    .when(a.focused, (el) => el.bg(t.selected))
    .cursor_pointer()
    .hover((s) => s.bg(t.hover))
    .on_hover((on, cx) => {
      if (on) view.hovered = a.address;
      else if (view.hovered === a.address) view.hovered = null;
      cx.notify();
    })
    .on_click(() => run("pane.focus", { pane: a.pane }))
    // 1: state_icon, machine, workspace, tab (+ fold, pin, time on the right)
    .child(h_flex().h(20).gap(7).items_center()
      .child(h_flex().w(16).flex_none().justify_center().child(statusIcon(t, a.status)))
      .when(Boolean(machine), (el) => el.child(div().flex_none().text_size(10).text_color(t.dim).child(machine)))
      .child(h_flex().flex_1().min_w(0).gap(5).items_center()
        .child(div().min_w(0).max_w(140).truncate().text_color(idle ? t.muted : t.foreground).child(a.space_name || tabName))
        .when(Boolean(tabName) && tabName !== a.space_name, (el) => el.child(div().flex_1().min_w(0).truncate().text_color(t.dim).child(`\u00b7 ${tabName}`))))
      .when(subs.length > 0, (el) => el.child(fold(view, t, a, subs)))
      .when(hovered, (el) => el.child(pinButton(view, t, a)))
      .when(!hovered && Boolean(when), (el) => el.child(div().flex_none().text_size(11).text_color(t.dim).child(duration(now - when)))))
    // 2: agent; its icon folds the sub-agents too
    .child(h_flex().gap(7).items_center()
      .when(Boolean(pic), (el) => el.child(h_flex().w(16).flex_none().justify_center().child(div().id(`agent-fold-${a.address}`)
        .when(subs.length > 0, (el) => el.on_click((_e, cx) => {
          cx.stop_propagation();
          toggle(view.folded, a.address);
          cx.notify();
        })).child(pic))))
      .child(line(a.program?.name || a.app || a.title || a.address, t.muted)))
    // 3: $space on its own line, aligned with the agent name
    .when(Boolean(piSpace), (el) => el.child(h_flex().gap(7).items_center()
      .when(Boolean(pic), (el) => el.child(div().w(16).flex_none()))
      .child(line(piSpace, t.dim))))
    // 4-7: $summary, $summary2, $ci, $mox (only when set)
    .when(Boolean(summary), (el) => el.child(line(summary, t.foreground)))
    .when(Boolean(summary2), (el) => el.child(line(summary2, t.muted)))
    .when(Boolean(ci), (el) => el.child(line(ci, ciColor(ci, t))))
    .when(Boolean(mox), (el) => el.child(line(mox, t.muted)));
}
