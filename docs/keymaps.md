# Keymaps

This document lists repo-owned keymaps. LazyVim and plugin defaults can add more mappings; inspect them in Neovim with `:LazyKeys`.

## Policy

- OmniWM owns the global `Ctrl+Opt` namespace: every OmniWM hotkey is `Ctrl+Opt` (plus `Shift` for the "move" variants).
- The Corne sends the arrow keys for `Ctrl+Opt+H/J/K/L` (QMK key overrides, own fork), so `Ctrl+Opt+H/J/K/L` focuses left/down/up/right there.
- Ghostty native tab shortcuts are unbound; pane/split shortcuts stay enabled.
- Neovim disables `<A-j>` and `<A-k>` in insert/normal/visual modes to avoid accidental conflicts.
- `./dots update` takes `Ctrl+Space` and `Ctrl+Opt+Space` off macOS: it turns off the two input-source shortcuts (symbolic hotkeys 60, "Select the previous input source", and 61, "Select next source in Input menu"), so `Ctrl+Space` reaches apps (Neovim, tmux) and `Ctrl+Opt+Space` is free for OmniWM's command palette. To turn one back on: System Settings → Keyboard → Keyboard Shortcuts → Input Sources (it lasts until the next `./dots update`).

## Neovim

### Core navigation

| Key | Mode | Action |
| --- | --- | --- |
| `Ctrl-h/j/k/l` | normal | Move between Neovim windows or tmux panes when available |
| `Ctrl-\` | normal | Move to last active Neovim window or tmux pane |
| `Ctrl-Space` | normal | Move to next Neovim window or tmux pane |
| `Ctrl-Up/Down` | normal | Increase/decrease window height |
| `Ctrl-Left/Right` | normal | Decrease/increase window width |
| `Shift-h/l` | normal | Previous/next buffer |
| `Ctrl-s` | normal | Save current file with notification |
| `Ctrl-c` | insert/normal/visual | Escape to normal terminal state |
| `Esc` | normal | Clear search highlight |
| `Ctrl-b` | insert | Delete word |

### Files, search, git, terminal

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>e` | normal | Toggle Neo-tree |
| `-` | normal | Open Oil parent directory |
| `<leader>E` | normal | Open Oil floating window |
| `<leader>-` | normal | Open Oil in current file directory |
| `<leader>ff` | normal | FzfLua find files |
| `<leader>fg` | normal | FzfLua live grep |
| `<leader>fb` | normal | FzfLua buffers |
| `<leader>fh` | normal | FzfLua help tags |
| `<leader>fr` | normal | FzfLua recent files |
| `<leader>fs` | normal/visual | Rip substitute |
| `<leader>fm` | normal | Open mini.files at current buffer/cwd |
| `<leader>sg` | visual | Grep selected text |
| `<leader>sG` | visual | Grep selected text from project root |
| `<leader>gg` | normal | LazyGit |
| `<leader>gb` | normal | Gitsigns blame line |
| `<leader>gd` | normal | Gitsigns diff this |
| `<leader>tt` | normal | Toggle terminal |
| `<leader>bd` | normal | Delete buffer |
| `<leader>bq` | normal | Delete other buffers |
| `<leader>md` | normal | Delete all marks |
| `<leader>ha` | normal | Add current file to Harpoon |
| `<leader>hh` | normal | Open Harpoon quick menu |
| `<leader>h1..h4` | normal | Jump to Harpoon entry 1..4 |
| `<leader>uH` | normal | Convert hex colors on the current line to `hsl(...)` |

### Editor utilities

| Key | Mode | Action |
| --- | --- | --- |
| `gpd` | normal | Preview definition |
| `gpD` | normal | Preview declaration |
| `gpi` | normal | Preview implementation |
| `gpy` | normal | Preview type definition |
| `gpr` | normal | Preview references |
| `gP` | normal | Close preview windows |
| `<leader>cs` | normal | Symbols outline |

### OpenCode

| Key | Mode | Action |
| --- | --- | --- |
| `<leader>aa` | normal | Toggle OpenCode |
| `<leader>as` | normal/visual | Submit selected context |
| `<leader>ai` | normal/visual | Ask OpenCode |
| `<leader>aI` | normal/visual | Ask with `@this` context |
| `<leader>ab` | normal/visual | Ask about current buffer |
| `<leader>ap` | normal/visual | Prompt with `@this` |
| `<leader>ape` | normal/visual | Explain |
| `<leader>apf` | normal/visual | Fix |
| `<leader>apd` | normal/visual | Diagnose |
| `<leader>apr` | normal/visual | Review |
| `<leader>apt` | normal/visual | Test |
| `<leader>apo` | normal/visual | Optimize |

### DAP

| Key | Action |
| --- | --- |
| `<leader>db` | Toggle breakpoint |
| `<leader>dB` | Conditional breakpoint |
| `<leader>dc` | Continue |
| `<leader>da` | Run with args |
| `<leader>dC` | Run to cursor |
| `<leader>dg` | Go to line without executing |
| `<leader>di` | Step into |
| `<leader>dO` | Step over |
| `<leader>do` | Step out |
| `<leader>dp` | Pause |
| `<leader>dr` | Toggle REPL |
| `<leader>dl` | Run last |
| `<leader>dt` | Terminate |
| `<leader>dw` | Widgets hover |

### UI utilities

| Key | Action |
| --- | --- |
| `<leader>?` | Show buffer-local keymaps |
| `<leader>ud` | Toggle docs view |
| `<leader>z` | Toggle Zen Mode |
| `<leader>ut` | Toggle Twilight |
| `<leader>uk` | Toggle Screenkey |

## tmux

Prefix is `Ctrl-a`.

| Key | Action |
| --- | --- |
| `Ctrl-a` then `r` | Reload tmux config |
| `Ctrl-a` then `h/j/k/l` | Select pane left/down/up/right |
| `Alt-Left/Right/Up/Down` | Select pane by direction |
| `Ctrl-a` then `Shift-Left/Right` | Previous/next window |
| `Alt-H/L` | Previous/next window |
| `Ctrl-a` then `%`, `\` or `\|` | Side-by-side split in current path |
| `Ctrl-a` then `"`, `-` or `_` | Stacked split in current path |
| `Ctrl-a` then `c` | New window in current path |
| `Alt-g` | Toggle scratch session popup (80% × 80%) |
| `Ctrl-a` then `X` | Kill all other sessions after confirm |
| `Ctrl-a` then `I` | Install TPM plugins |

### Pane resize

| Key | Action |
| --- | --- |
| `Ctrl-a` then `H` | Resize pane left 5 cells (repeatable) |
| `Ctrl-a` then `J` | Resize pane down 5 cells (repeatable) |
| `Ctrl-a` then `K` | Resize pane up 5 cells (repeatable) |
| `Ctrl-a` then `L` | Resize pane right 5 cells (repeatable) |

### Pane sync

| Key | Action |
| --- | --- |
| `Ctrl-a` then `e` | Toggle synchronize-panes (status bar shows SYNC when on) |

### Layouts

| Key | Action |
| --- | --- |
| `Ctrl-a` then `M-1` | even-horizontal layout |
| `Ctrl-a` then `M-2` | even-vertical layout |
| `Ctrl-a` then `M-3` | main-horizontal layout |
| `Ctrl-a` then `M-4` | main-vertical layout |
| `Ctrl-a` then `M-5` | tiled layout |

### Navigation shortcuts

| Key | Action |
| --- | --- |
| `Ctrl-a` then `Tab` | Jump to last active window |
| `Ctrl-a` then `Backspace` | Jump to last active session |

### fzf pickers

Requires `fzf` on PATH (already in dotfiles stack).

| Key | Action |
| --- | --- |
| `Ctrl-a` then `f` | fzf session picker (80% × 70% popup) |
| `Ctrl-a` then `w` | fzf session/window tree picker (80% × 70% popup) |
| `Ctrl-a` then `g` | LazyGit popup in the current pane's directory (80% × 80%) |

### Status indicators

| Indicator | Condition |
| --- | --- |
| `·PREFIX·` (yellow) | Visible in status-right while prefix key is active |
| `·SYNC·` (red) | Visible in status-right while synchronize-panes is on |

### Breaking changes

- `prefix + L` no longer maps to last-window. Use `prefix + Tab` instead. `prefix + L` now resizes the current pane right by 5 cells.

Copy mode uses vi keys: `v` begins selection, `Ctrl-v` toggles rectangle selection, `y` copies and exits.

## Ghostty

| Key | Action |
| --- | --- |
| `Alt-v` | New split right |
| `Alt-d` | New split down |
| `Alt-h/j/k/l` | Focus split left/down/up/right |
| `Ctrl-Shift-h/j/k/l` | Resize split left/up/down/right as configured |
| `Cmd-k` | Clear screen |
| `Shift-Enter` | Send escaped newline |
| `Alt-s` | Write screen file to paste |

## OmniWM

Hotkeys come from the tracked `content/home/.config/omniwm/settings.luau` (`hotkeys`; every id not listed here is `Unassigned`, including OmniWM's global `undo`/`redo`). Bindings set to `Default` are OmniWM's keys inside the command palette and the overview, not global hotkeys. OmniWM writes that file when you change a hotkey in its Settings window.

`settings.luau` holds one binding per action, so the extra `Ctrl+Opt(+Shift)+H/J/K/L` chords live in the tracked `content/home/.config/omniwm/init.luau` (OmniWM's config script, `omniwm.keymap.set`), linked to `~/.config/omniwm/init.luau` on macOS. OmniWM reads it at start, so restart OmniWM after editing it.

### Focus and move

| Key | Action |
| --- | --- |
| `Ctrl+Opt+←/↓/↑/→` or `Ctrl+Opt+H/J/K/L` | Focus left/down/up/right (`H/J/K/L` is a native OmniWM binding from `init.luau`, no longer only the Corne key overrides, which keep working) |
| `Ctrl+Opt+Shift+←/↓/↑/→` or `Ctrl+Opt+Shift+H/J/K/L` | Move window left/down/up/right (`H/J/K/L` from `init.luau`, like focus) |
| `Ctrl+Opt+Home` / `End` | Focus first / last column |
| `Ctrl+Opt+Shift+Home` / `End` | Move column to first / last |
| `Ctrl+Opt+Shift+Page Up` / `Page Down` | Move column to the workspace above / below |
| `Ctrl+Opt+G` | Focus next monitor |
| `Ctrl+Opt+B` | Focus previous monitor |
| `Ctrl+Opt+T` | Focus last monitor (toggle) |

### Workspaces

Hold `Shift` as well to move the focused window to the workspace instead of switching to it.

| Key | Action |
| --- | --- |
| `Ctrl+Opt+Q/W/E` | Workspaces `Q/W/E` (built-in display) |
| `Ctrl+Opt+A/S/D` | Workspaces `A/S/D` (built-in display) |
| `Ctrl+Opt+Z/X/C` | Workspaces `Z/X/C` (built-in display) |
| `Ctrl+Opt+1..5` | Workspaces `1..5` (Secondary display) |
| `Ctrl+Opt+6..9`, `Ctrl+Opt+0` | Workspaces `6..9` and `10` (Tertiary display) |
| `Ctrl+Opt+Tab` | Workspace back and forth |

### Layout and sizing

| Key | Action |
| --- | --- |
| `Ctrl+Opt+/` | Toggle workspace layout (clicking the layout glyph in the workspace bar does the same) |
| `Ctrl+Opt+V` | Toggle column tabbed |
| `Ctrl+Opt+Y` | Consume a window into the column: stacks them vertically |
| `Ctrl+Opt+O` | Take the window out of its column into a new one (horizontal) |
| `Ctrl+Opt+Return` | Toggle fullscreen |
| `Ctrl+Opt+Shift+Space` | Toggle focused window floating |
| `Ctrl+Opt+Shift+R` | Raise all floating windows |
| `Ctrl+Opt+.` / `Ctrl+Opt+,` | Cycle column width forward / backward (⅓, ½, ⅔) |
| `Ctrl+Opt+Shift+.` / `Ctrl+Opt+Shift+,` | Cycle window height forward / backward |
| `Ctrl+Opt+U` / `Ctrl+Opt+I` | Shrink / grow container (U and I: base layer on the Corne) |
| `Ctrl+Opt+Shift+U` / `Ctrl+Opt+Shift+I` | Shrink / grow window (secondary span) |
| `Ctrl+Opt+F` | Expand container to the available space |
| `Ctrl+Opt+Shift+F` | Toggle container full span |
| `Ctrl+Opt+R` | Reset window secondary span |
| `Ctrl+Opt+Shift+B` | Balance sizes |

### Tools

| Key | Action |
| --- | --- |
| `Ctrl+Opt+Space` | Command palette (needs the macOS input-source shortcut off, see [Policy](#policy)) |
| `Ctrl+Opt+P` | Command palette, windows only (search a window in any workspace) |
| `Ctrl+Opt+M` | Menu anywhere |
| `` Ctrl+Opt+` `` | Quake terminal |
| `Ctrl+Opt+Shift+O` | Overview |
