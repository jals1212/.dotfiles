# Tools

Brief usage for each managed CLI tool. Nvim covered separately. Tool-specific keybindings are in [keymaps.md](keymaps.md).

## Shell and prompt

### Zsh + Zinit

Login shell with completions and history search. Plugin inventory: [plugins.md](plugins.md).

**Init cache.** zoxide, mise and starship generate their zsh init script at startup. `_dots_init_cache` (in `functions.zsh`) keeps each in `$XDG_CACHE_HOME/zsh/init-<tool>.zsh` so a new shell sources a file instead of forking the tool (about 40 ms of a 0.28 s start on the author's Mac). A cache is rebuilt when the tool binary changes (command path, resolved path, inode, size, mtime), and a truncated or foreign file is ignored in favour of the live `eval`. mise is cached only in a shell that inherits no mise state (`MISE_SHELL`, `__MISE_*` unset): its script embeds the current `PATH`, which the cache rewrites to read the PATH of the shell that sources it. A change to mise *settings* that alters its script is not detected; delete `init-mise.zsh`. `DOTS_INIT_CACHE=0` turns the cache off. `tools.zsh` is sourced, not a `zinit snippet`: zinit serves its own stale copy of a snippet until `zinit update`.

### Starship — [docs](https://starship.rs/)

Prompt renderer (Homebrew binary, initialized from the ZDOTDIR `.zshrc`). Config at `~/.config/starship.toml`; the active theme is the `palette` selected inside its `dots:theme` fence, which `./dots theme <theme> <flavor>` rewrites in place (all per-theme palettes live in that one file). Starship re-reads its config each prompt, so no `exec zsh` is needed.

### Zoxide — [docs](https://github.com/ajeetdsouza/zoxide)

Smarter `cd`. Learns frecency. Usage: `z <partial>` jumps to a frecent dir; `zi` opens an fzf picker over the database. Replaces `cd` for repeated paths.

### Mise — [docs](https://mise.jdx.dev/)

Polyglot runtime/version manager (Node, Python, Go, etc.). Activated in zsh. Common: `mise use node@lts`, `mise install`, `mise ls`. Project pinning via `.mise.toml` or `.tool-versions`.

## Terminal and multiplexer

### Ghostty — [docs](https://ghostty.org/docs)

Terminal emulator, installed only when `ghostty` is selected with `./dots components` (macOS cask; the config is linked on any OS once selected, and `./dots doctor` skips its checks when unselected or on Linux). Splits and resize bindings documented in [keymaps.md](keymaps.md#ghostty). Theme managed by `./dots update`. Font chosen with `./dots font` (`jetbrains-mono` by default, or `iosevka`), written to `~/.config/ghostty/font.conf`.

### tmux — [docs](https://github.com/tmux/tmux/wiki)

Multiplexer, installed with gitmux only when `tmux` is selected with `./dots components` (config linked, theme reloaded and doctor checks run only then). Prefix `Ctrl-a`. Use `tx` to attach to or create the main session. Plugin inventory in [plugins.md](plugins.md#tmux-plugins). Full key table: [keymaps.md](keymaps.md#tmux). Aliases for session management: `tx`, `txa`, `txl`, `txk` (see [aliases.md](aliases.md)).

### Rex

macOS terminal multiplexer app (`com.superlogical.rex`), opt-in with `./dots components` (`rex`, independent of the Herdr ids: both can be selected). Rex has no Homebrew cask, so `content/home/.config/dots/rex-install.sh` installs it: it reads the Sparkle appcast `https://blob.superlogical.com/public/rex-app/stable/appcast.xml`, downloads the first DMG enclosure (it must live on `blob.superlogical.com`), mounts it read-only, checks the code signature and the bundle id, and copies `Rex.app` to `/Applications`. It runs from `./dots update` (a dotbot step) and from the targeted install of `./dots components`; it is skipped on Linux, when `rex` is not selected and when `/Applications/Rex.app` already exists. It is unpinned and a failure only warns. Rex.app bundles its own `rex` CLI (not managed here) and updates itself; no `init.lua` or other Rex config is linked yet. Unchecking `rex` removes `/Applications/Rex.app` (never while Rex is running); `./dots doctor` checks the app only while `rex` is selected on macOS.

### Tailscale — [docs](https://tailscale.com/kb)

Opt-in with `./dots components` (`tailscale`; unchecking uninstalls it). On **macOS** it installs the official standalone Tailscale app through the Homebrew cask `tailscale-app` (it runs its own system extension/daemon and updates itself); the old brew formula is no longer installed there because it never ran a daemon and conflicts with the app's CLI. Open Tailscale from `/Applications` and sign in from the menu bar; the `tailscale` CLI is enabled from the app's settings. On **Linux** it installs the brew formula `tailscale` (there is no cask): dots does not start the daemon, so run `sudo brew services start tailscale`, then `tailscale up`. Unchecking `tailscale` on macOS uninstalls the cask, and the old formula too if it is installed. **Migrating a Mac that already had the formula:** `./dots update` installs the cask but never removes the formula; `./dots doctor` WARNs (never fails) `tailscale formula: installed on macOS; the app replaces it: brew uninstall tailscale` while both are present, so run `brew uninstall tailscale` and then `./dots update`. `./dots doctor` checks `/Applications/Tailscale.app` on macOS and the `tailscale` command on Linux while `tailscale` is selected.

### Herdr

Agent workspace multiplexer. Config: `~/.config/herdr/config.toml`. Prefix: `Ctrl-a`; agent panel sorted by spaces. Theme follows `./dots theme` through the fenced `theme.name` setting. Each Herdr piece is opt-in with `./dots components`: `herdr-tui` (the `herdr` formula), `herdr-core` (Herdr's official core installer, `https://releases.herdr.dev/core/install.sh`, macOS and Linux; skipped when `herdr-core` is already installed, and on Linux when the app is selected; Homebrew has no core package) and `herdr-app` (the `herdr-app` cask on macOS Apple silicon, which brings no core; `./dots update` first moves an official `~/Applications/Herdr.app` install out, after asking; on Linux the official app installer `https://releases.herdr.dev/app/install.sh`, which brings the core). The app is a separate program built on herdr-core and does not share agents with the TUI. The config is linked and the theme fence applied when any Herdr component is selected. With `herdr-app` selected, the app's own files that are the person's are linked too: `~/.config/herdr-app/settings.json`, `keys.json`, `layouts/jals1212.json` and the `mods/jals1212` mod folder (Herdr app writes through the links; its state files such as `shared.json`, `view.json` and `window.json` stay out of the repo, and the mod's `gpui-kit.d.ts`, rewritten on every start, is ignored). The app's font is the `font` value of that tracked `settings.json` (`content/home/.config/herdr-app/settings.json`): `./dots font` does not change it, so edit that file instead. The installers are unpinned and a failure only warns; `./dots update` and the targeted install of `./dots components` both run them through `content/home/.config/dots/herdr-install.sh`.

### OmniWM — [docs](https://github.com/OmniNull/OmniWM)

Tiling window manager (macOS), installed on every Mac from the official `omniwm` cask (no tap). It needs macOS 26 (Tahoe) on Apple Silicon, the Accessibility and Input Monitoring permissions, and "Displays have separate Spaces" turned on (System Settings → Desktop & Dock → Mission Control). Start at login is set by hand in OmniWM Settings → General → Startup; the dotfiles cannot set it. Owns the `Ctrl+Opt` namespace; workspaces, focus and move, sizing and the command palette are in [keymaps.md](keymaps.md#omniwm).

On macOS only, `./dots update` links `~/.config/omniwm/settings.luau` to `content/home/.config/omniwm/settings.luau` (OmniWM 0.9 moved its config from TOML to Luau). OmniWM writes through the link, so changes made in its Settings window show up in the repo as edits to that file; review them before committing (toggling one setting can rewrite others). It also links the workspace bar files under `shell/`: `shell.luau`, `themes/menubar.luau`, `widgets/workspaces/` and `widgets/layout/`, plus `init.luau` (OmniWM's config script, next to `settings.luau`). The rest of `shell/` (`default/`, `omniwm.d.luau`, the generated `themes/wallpaper.toml`) belongs to OmniWM.

Display UUIDs stay out of the repo: the tracked file has no `monitors` ranking rows, no `routing.arrangements` rows and no `displayUUID`, `monitorDisplayUUID` or `displayId` keys (`tests/omniwm_config.bats` fails when they come back). Workspaces keep their roles (`main`, `secondary`, `tertiary`): without a ranking, Main is the display with the macOS menu bar and Secondary and Tertiary follow the macOS display arrangement, so set the menu bar and the arrangement in System Settings → Displays. If OmniWM rewrites the file with those rows, drop them before committing.

The workspace bar sits below the macOS menu bar, transparent, with only the workspaces on the left and the system stats on the right (`shell/shell.luau`). The `menubar` theme is OmniWM's catppuccin with white text, so the bar reads like the macOS menu bar. The workspaces widget is OmniWM's, modified to hide empty numeric workspaces on the bar that holds the letter workspaces. The current workspace also shows next to the OmniWM icon in the macOS menu bar (`statusBar.showIcon` and `showWorkspaceName`). The vertical bar (`position = "left"`) is not used: in OmniWM 0.8.0 it hides the macOS menu bar on start and may not draw the workspaces. Amphetamine keeps owning sleep prevention (`preventSleepEnabled = false`).

The layout widget (`shell/widgets/layout/`, an own widget) is a glyph before the system stats: `rectangle.split.3x1` for niri, `rectangle.split.2x2` for dwindle, for the focused workspace of that bar. Clicking it toggles the layout of the focused workspace, like `Ctrl+Opt+/`, and its tooltip names the layout and the click. It does not read `Bar.layout` (that needs `statusBar.showLayout`, which would also put the layout in the macOS menu-bar item, so it stays `false`): `init.luau` publishes the layout of every visible workspace as the shell key `layout.<workspace name>` (the workspace name is the bar workspace id the widget reads) on `layout.changed` and `workspace.active`, and registers the `toggle-layout` command the click calls. OmniWM reads `init.luau` only at start, so restart OmniWM after editing it.

OmniWM 0.9 converts a `settings.toml` it finds to `settings.luau` once and stops reading the TOML file; it does the same for `shell/shell.toml`. Themes and widget settings are Luau files too (`themes/<name>.luau`, `widgets/<name>/settings.luau`): a `.toml` theme is ignored, and the bar logs `no theme named …`. The repo tracks only the Luau files. Old TOML links left by an earlier install dangle once the repo files are gone: `./dots clean` removes them (it removes broken symlinks that point into this repo), then run `./dots update`.

## Editors

### Terminal editor (`$EDITOR` / `$VISUAL`)

`./dots editor <nvim|fresh>` chooses the editor the terminal opens (`./dots editor` alone opens a picker, `--current` shows it; also a row in the `./dots` menu). It is recorded machine-locally as `DOTS_EDITOR` in `~/.config/zsh/local.zsh`; `~/.config/zsh/.zshenv` exports `EDITOR="${DOTS_EDITOR:-nvim}"` and `VISUAL="$EDITOR"` after sourcing it, so nvim is the default. It installs nothing: select `nvim` and/or `fresh` with `./dots components` (the command warns when the chosen editor is not selected). `fresh` is the Homebrew `fresh-editor` formula and runs as `fresh`. Open a new shell to use the change.

### VSCodium — [docs](https://vscodium.com/)

GUI editor (macOS cask), installed only when `vscodium` is selected with `./dots components` (with `duti`; the links, the duti step and the doctor check run only then and only on macOS). `./dots update` uses `duti` to register VSCodium (`com.vscodium`) as the default app for code and text files, from `~/.config/duti/vscodium.duti`; `.html` and `.xml` are left to their existing handlers. Re-apply manually with `duti ~/.config/duti/vscodium.duti`. Terminal `$EDITOR`/`$VISUAL` are not touched by this component (see `./dots editor`).

A Finder Quick Action, **Open in VSCodium** (right-click a file or folder → Quick Actions), is linked to `~/Library/Services/Open in VSCodium.workflow` when `vscodium` is selected. If it does not show up right away, run `/System/Library/CoreServices/pbs -flush`.

## File viewing and listing

### bat — [docs](https://github.com/sharkdp/bat)

`cat` with syntax highlighting and paging. Aliased to `cat`. Theme deployed to `~/.config/bat/themes/dots.tmTheme` and selected by `~/.config/bat/config`. Useful flags: `--style=plain`, `--language=md`, `-A` (show non-printable). `bat cache --build` runs automatically during `update` when bat is present. On Debian/Ubuntu the binary is `batcat`: the zsh config uses it under that name (`DOTS_BAT`) and aliases `bat` to it; see [Linux status](install.md#linux-status) for the cache step.

### eza — [docs](https://eza.rocks/)

Modern `ls`. Aliased to `ls`, `ll`, `la`, `lt`. Icons + group-dirs-first by default. Color shell snippet sourced from `~/.config/eza/theme.sh`.

### fd — [docs](https://github.com/sharkdp/fd)

Fast user-friendly `find`. Aliased to `find`. Common: `fd <pattern>`, `fd -e ts -x prettier -w`, `fd -H` (hidden). Drives `FZF_DEFAULT_COMMAND`. On Debian/Ubuntu the binary is `fdfind`: the zsh config uses it under that name (`DOTS_FD`) and aliases `fd` to it.

### ripgrep (rg) — [docs](https://github.com/BurntSushi/ripgrep)

Fast recursive grep. Aliased to `grep`. `rg <pat>`, `rg -tlua 'symbol'`, `rg -l --files-with-matches`.

### jq — [docs](https://jqlang.org/manual/)

JSON processor. Use globally with `<cmd> J '.field'` (global alias `J='| jq'`). Standalone: `jq '.[] | .name' file.json`.

### jless — [docs](https://jless.io/)

TUI JSON browser. Suffix-aliased: open with `file.json` (suffix alias). Direct: `jless file.json`. Navigation: vim keys, `e/c` expand/collapse.

## Fuzzy finding

### fzf — [docs](https://junegunn.github.io/fzf/)

Fuzzy finder with previews on `Ctrl-T` (files) and `Alt-C` (directories). `Ctrl-R` opens fzf's own history search; `Up` opens a custom one — see [aliases.md](aliases.md#shell-keybindings). tmux pickers live at prefix `f` (sessions) and prefix `w` (session/window tree).

## Git and docker

### OrbStack — [docs](https://docs.orbstack.dev/)

Local container runtime. Start it with `orb start` and stop it with `orb stop`. OrbStack activates the `orbstack` Docker context automatically, so no global `DOCKER_HOST` is needed.

### Docker CLI — [docs](https://docs.docker.com/reference/cli/docker/)

OrbStack provides and updates Docker, Compose, and Buildx. Verify them with `docker version`, `docker compose version`, and `docker buildx version` after starting OrbStack.

### Git + hub — [git docs](https://git-scm.com/doc) · [hub docs](https://hub.github.com/)

`hub` extends `git` with GitHub commands and is aliased to `git`. Examples: `git pr list`, `git clone owner/repo` (shorthand), `git browse`. Falls back to plain git for unknown subcommands.

### LazyGit — [docs](https://github.com/jesseduffield/lazygit)

Git TUI. Aliased to `lg`. Theme written to `~/.config/lazygit/config.yml`. Common actions: stage hunks with `Space`, commit with `c`, push with `P`, log with `l`.

### LazyDocker — [docs](https://github.com/jesseduffield/lazydocker)

Docker/Compose TUI. Aliased to `ld`. Mirrors lazygit's panel/key model over containers, images, volumes, networks.

## System and monitoring

### bottom (btm) — [docs](https://clementtsang.github.io/bottom/)

System monitor. Aliased to `top`. Theme at `~/.config/bottom/bottom.toml`. Toggle widgets with `Tab`, freeze with `f`, kill process with `dd`.

### dust — [docs](https://github.com/bootandy/dust)

`du` alternative with bar visualization. Aliased to `du`. `dust -d 3` for depth limit; `dust -r` reverse sort.

### gping — [docs](https://github.com/orf/gping)

Graphical ping with throughput chart. Aliased to `ping`. `gping host1 host2` to compare.

## Misc

TUI primitives used by `./dots`: no external dependency. `./dots` ships its own POSIX sh pickers (`tui_choose`), confirms (`tui_confirm`) and cards (`tui_card`) in `src/lib/tui.sh` (↑↓/jk move, enter selects, q or esc cancels).

## Themes

Theme deployment covered in [themes.md](themes.md). Switch theme with `./dots theme <family> <flavor>` (or `./dots update --yes --theme=<family> --flavor=<flavor>` to also rerun the base config).
