// What a row says after its space: the tab someone named or the agent's own title.

import { panes, spaces } from "herdr";

const clean = (s) => (s ?? "").replace(/^[^\p{L}\p{N}]+/u, "").trim();

function leadPanes(all) {
  const leads = new Map();
  for (const p of all) {
    if (!p.terminal) continue;
    const current = leads.get(p.tab);
    // First agent, else first focused terminal, else first terminal in the tab.
    if (!current || (!current.program?.agent && (p.program?.agent || (!current.focused && p.focused)))) leads.set(p.tab, p);
  }
  return leads;
}

function title(tab, l) {
  const prog = l?.program?.name;
  const live = clean(l?.title);
  const telling = live && live !== prog && !/^[~/]|^[A-Za-z]:\\/.test(live) && !live.includes("@") && live.toLowerCase() !== l?.program?.key;
  return (tab.name === prog || !tab.named) && telling ? live : tab.name;
}

// Each agent's tab label: its tab's title, else the agent's own title or program.
export function tabLabels(list) {
  // Read the pane snapshot once: every host read copies the whole list into JS.
  const leads = leadPanes(panes());
  const byTab = new Map(spaces().flatMap((s) => s.tabs).map((tab) => [tab.id, title(tab, leads.get(tab.id))]));
  const labels = new Map(list.map((a) => [a.address, byTab.get(a.tab) ?? (a.title || a.program?.name || "")]));
  return (a) => labels.get(a.address);
}
