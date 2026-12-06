// Agents in grouped or priority views; parents take their most urgent sub-agent's place.
// A viewed done agent stays in Done until left.
//
// main.js    the view: its state across renders and how a render is put together
// sorts.js   grouping (none, herdr space, Pi space), priority order and the sort popup
// row.js     an agent's row, the rail's row, fold and pin buttons
// subagents.js  the sub-agent tree and its rows
// status.js  state ranks and icons;  tabs.js  tab labels;  format.js  time and program icons
// layout.js  the sidebar's width and rail

import { View, div, svg } from "gpui-kit";
import { v_flex, h_flex } from "gpui-base";
import { agents, terminals, focused, run, theme, setAgentOrder, openOverlay, props } from "herdr";
import { narrow, toggleSidebar } from "./layout.js";
import { RANK, kidStatus, topStatus, statusIcon } from "./status.js";
import { viewOf, groupOf, togglePriority, PRIORITY, sortIcon, groupMenu, sortAgents, groupAgents } from "./sorts.js";
import { childIndex, tree, subRow } from "./subagents.js";
import { agentRow, railRow } from "./row.js";
import { tabLabels } from "./tabs.js";

export default class Agents extends View {
  init(_props, cx) {
    if (props()?.groupMenu) return;
    this.folded = new Set();
    // Each agent's last state and when it changed (ms), kept across restarts.
    this.changed = JSON.parse(localStorage.getItem("changed") ?? "{}");
    this.pendingPins = JSON.parse(localStorage.getItem("pins") ?? "[]");
    if (!this.pendingPins.length) localStorage.removeItem("pins");
    this.migratingPins = new Set();
    cx.timer.every(30000, (cx) => cx.notify());
  }

  // Stamps agents whose state changed. Done and idle count as one: looking at a
  // finished agent turns done into idle, and looking isn't the agent doing anything.
  track(list, now) {
    let dirty = false;
    for (const a of list) {
      const s = a.status === "done" ? "idle" : a.status;
      if (this.changed[a.address]?.s === s) continue;
      this.changed[a.address] = { s, at: now };
      dirty = true;
    }
    if (!dirty) return;
    // Gone and old: the list alone is empty right after a start.
    const listed = new Set(list.map((a) => a.address));
    for (const [k, c] of Object.entries(this.changed)) if (!listed.has(k) && now - c.at > 30 * 86400000) delete this.changed[k];
    localStorage.setItem("changed", JSON.stringify(this.changed));
  }

  // Keep offline pins until their terminal returns, and keep each pending until
  // core echoes the label so a failed write doesn't erase the old pin.
  migratePins(all) {
    const listed = new Map(all.filter((t) => t.state === "live").map((t) => [t.address, t]));
    const pending = this.pendingPins.filter((address) => {
      const terminal = listed.get(address);
      if (!terminal) return true;
      if (terminal.labels?.["herdr.pinned"]) return false;
      if (!this.migratingPins.has(address)) {
        this.migratingPins.add(address);
        run("terminal.pin", { terminal: address, pinned: true });
      }
      return true;
    });
    if (pending.length === this.pendingPins.length) return;
    this.pendingPins = pending;
    if (pending.length) localStorage.setItem("pins", JSON.stringify(pending));
    else localStorage.removeItem("pins");
  }

  since(a) {
    return this.changed[a.address]?.at ?? 0;
  }

  // Looking at a done agent makes it idle; it stays with Done until you leave
  // it rather than drop away under you. Any other change moves it at once.
  hold(list) {
    const cur = list.find((a) => a.focused);
    const same = cur && cur.address === this.held?.address;
    // Arriving, or any change but done turning idle, sets what it was.
    if (!same || cur.status !== "idle") this.held = cur ? { address: cur.address, rank: RANK[cur.status] ?? 0 } : null;
  }

  rank(a) {
    const sawDone = a.address === this.held?.address && this.held.rank === RANK.done && a.status === "idle";
    return sawDone ? RANK.done : RANK[a.status] ?? 0;
  }

  // A group's header; it folds the group. Folded, it says how many and the most urgent state.
  // A priority section always shows its count, and its color already says the state.
  header(t, g) {
    const byPriority = !!g.section;
    const open = !this.folded.has(g.id);
    const top = topStatus(g.members.map((a) => a.status));
    return h_flex()
      .id(g.id)
      .px(8)
      .pt(8)
      .h(30)
      .flex_none()
      .gap(6)
      .items_center()
      .text_size(11)
      .font_medium()
      .cursor_pointer()
      .hover((s) => s.text_color(t.foreground))
      .on_click((_e, cx) => {
        open ? this.folded.add(g.id) : this.folded.delete(g.id);
        cx.notify();
      })
      .child(div().truncate().text_color(t[g.status] ?? t.dim).child(g.label))
      .when(byPriority || !open, (el) => el.child(div().text_color(t.dim).child(String(g.members.length))))
      .child(div().flex_1())
      .when(!open, (el) => el
        .when(!byPriority && top && top !== "idle", (el) => el.child(statusIcon(t, top)))
        .child(svg("mods/workspace-chrome/chevron-right.svg").size(11).flex_none().text_color(t.dim)));
  }

  render(cx) {
    const t = theme();
    if (props()?.groupMenu) return groupMenu(t);
    const collapsed = narrow();
    const view = viewOf();
    const now = Date.now();
    const shown = focused()?.agent;

    const listed = agents();
    this.listed = new Map(listed.map((a) => [a.address, a.status]));
    const all = terminals();
    // Row tags: summary/summary2 are terminal labels; space, ci and mox are the OSC 7501
    // child records of the same ids (core field `records.<id>.msg`, already decoded).
    this.tagsOf = new Map(all.map((x) => [x.address, {
      summary: x.labels?.summary,
      summary2: x.labels?.summary2,
      space: x.records?.space?.msg,
      ci: x.records?.ci?.msg,
      mox: x.records?.mox?.msg,
    }]));
    this.migratePins(all);
    this.track(listed, now);
    this.hold(listed);

    // Each agent's sub-agent tree, built once: urgency and the rows both use it.
    const kids = childIndex(all);
    const subsOf = new Map(listed.map((a) => [a.address, tree(kids, a.address)]));
    const urgency = new Map(listed.map((a) => [a.address, Math.max(this.rank(a), ...subsOf.get(a.address).map((s) => RANK[kidStatus(s.t, this.listed)] ?? 0))]));
    const by = {
      rankOf: (a) => urgency.get(a.address),
      since: (a) => this.since(a),
      // Pi space of an agent: the `space` OSC 7501 record reported by @jals1212/pi-spaces.
      piSpaceOf: (a) => this.tagsOf.get(a.address)?.space ?? "",
    };
    const { pinned, rest, list } = sortAgents(listed, view, by);
    setAgentOrder(list.map((a) => a.address));

    const ctx = { t, now, tabLabel: tabLabels(list), byPiSpace: view.group === "pispace" };
    const withKids = (a, i) => {
      if (collapsed) return [railRow(t, a, i)];
      const subs = subsOf.get(a.address);
      const r = agentRow(this, ctx, a, subs);
      if (this.folded.has(a.address)) return [r];
      return [r, ...subs.map((s) => subRow(t, s, shown, this.listed))];
    };
    const rows = collapsed
      ? list.flatMap(withKids)
      : groupAgents(pinned, rest, view, by).flatMap((g) => g.headless
        ? g.members.flatMap(withKids)
        : [this.header(t, g), ...(this.folded.has(g.id) ? [] : g.members.flatMap(withKids))]);

    return v_flex()
      .size_full()
      .min_h(0)
      .bg(t.chrome)
      .border_t(1)
      .border_color(t.border)
      .text_size(13)
      .when(!collapsed, (el) =>
        el.child(
          h_flex()
            .px(16)
            .h(41)
            .pt(14)
            .pb(5)
            .flex_none()
            .items_center()
            .justify_between()
            .child(div().text_size(11.5).font_medium().text_color(t.dim).child("Agents"))
            .child(
              h_flex()
                .gap(4)
                .items_center()
                // Priority order: a toggle, highlighted while on.
                .child(
                  div()
                    .id("ag-priority")
                    .p(3)
                    .rounded(5)
                    .when(view.priority, (el) => el.bg(t.hover))
                    .hover((s) => s.bg(t.hover))
                    .on_click((_e, cx) => {
                      togglePriority(view);
                      cx.notify();
                    })
                    .tooltip(view.priority ? "Order: by priority (click for default)" : "Order: default (click for priority)")
                    .child(sortIcon(PRIORITY, view.priority ? t.foreground : t.dim)),
                )
                // Grouping: opens the group popup.
                .child(
                  div()
                    .id("ag-group")
                    .p(3)
                    .rounded(5)
                    .hover((s) => s.bg(t.hover))
                    .on_click(() => openOverlay({ mod: "jals1212", kind: "popup", width: 200, height: 140, props: { groupMenu: true } }))
                    .tooltip(`Group agents by: ${groupOf(view).label}`)
                    .child(sortIcon(groupOf(view), view.group === "none" ? t.dim : t.foreground)),
                ),
            ),
        ),
      )
      .when(list.length === 0 && !collapsed, (el) =>
        el.child(div().px(12).text_size(12).text_color(t.dim).child("No agent status yet. Agents show up here when they report their status. Older versions and agents inside tmux may not.")),
      )
      .child(v_flex().id("ag-list").flex_1().min_h(0).px(collapsed ? 0 : 8).overflow_y_scrollbar().mode("always").children(rows))
      .when(collapsed, (el) =>
        el.child(
          h_flex()
            .h(28)
            .items_center()
            .justify_center()
            .child(
              div()
                .id("collapse")
                .text_size(13)
                .text_color(t.dim)
                .hover((s) => s.text_color(t.foreground))
                .on_click(toggleSidebar)
                .child("\u00bb"),
            ),
        ),
      );
  }
}
