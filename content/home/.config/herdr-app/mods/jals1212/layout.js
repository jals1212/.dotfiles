// The sidebar this view lives in: how wide it is and how to fold it to a rail.
// Mirrors mods/jals1212-side/sidebar.js so both toggles agree on sizes and on
// the remembered width.

import { run, shared, setShared, window, layout, layoutOptions } from "herdr";

function find(node, id) {
  if (node?.id === id) return node;
  for (const child of node?.children ?? []) {
    const found = find(child, id);
    if (found) return found;
  }
  return null;
}

const expanded = width => typeof width === "number" && width >= 160;
// Default sizes come from the layout's options (Settings > Look).
const defaultWidth = () => {
  const width = Number(layoutOptions().sidebar_width);
  return expanded(width) ? width : 268;
};
const railWidth = () => {
  const folded = Number(layoutOptions().sidebar_folded_width);
  if (folded > 0 && !expanded(folded)) return folded;
  return window()?.platform === "macos" ? 76 : 44;
};
const widthKey = () => JSON.stringify(["sidebar.width", shared("layout")]);

// The sidebar's rail goes by its width, not a flag: dragging its edge narrows it too.
export const narrow = () => !expanded(find(layout(), "sidebar")?.size?.px ?? Infinity);

// To the rail, or back to the width it had (the configured default if none).
export function toggleSidebar() {
  const width = find(layout(), "sidebar")?.size?.px;
  const folding = !narrow();
  if (folding) setShared(widthKey(), width);
  // Mods edited before the rail went by width still read the flag.
  setShared("sidebar.collapsed", folding);
  const remembered = shared(widthKey());
  run("layout.resize", { id: "sidebar", px: folding ? railWidth() : expanded(remembered) ? remembered : defaultWidth() });
}
