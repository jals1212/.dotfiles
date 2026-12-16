#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# tests/omniwm_config.bats
# OmniWM is installed from the official cask. Since OmniWM 0.9 its config is
# Luau: settings.luau and the workspace bar's shell files (shell.luau, the
# menubar theme, the workspaces widget and the layout widget) are tracked under
# content/home/.config/omniwm/; the rest of shell/ is managed by OmniWM and
# stays out of the repo. The tracked settings.luau must never carry display
# UUIDs: monitor ranking rows, routing arrangement rows and any displayUUID /
# monitorDisplayUUID / displayId key stay out of the repo.
# Pure file checks; nothing touches the real ~/.config/omniwm.

REPO_ROOT_REAL="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
OMNIWM="${REPO_ROOT_REAL}/content/home/.config/omniwm"
SETTINGS="${OMNIWM}/settings.luau"
INIT="${OMNIWM}/init.luau"
LAYOUT_WIDGET="${OMNIWM}/shell/widgets/layout/init.luau"
SHELL_CONFIG="${OMNIWM}/shell/shell.luau"
CONFIG="${REPO_ROOT_REAL}/config/install.conf.yaml"
BREWFILE="${REPO_ROOT_REAL}/config/Brewfile"

# _link_if <destination> — the `if:` predicate of a dotbot link entry
# (entries are: destination, path, if).
_link_if() {
    grep -A2 -F "    ${1}:" "${CONFIG}" | grep -F 'if:'
}

# _top_block <file> <key> — the top-level `    key = { ... },` table of a
# settings.luau file, as written by OmniWM (4-space indent, closing `    },`).
_top_block() {
    sed -n "/^    ${2} = {\$/,/^    },\$/p" "${1}"
}

# --- tracked settings.luau: no display UUIDs ----------------------------------

@test "tracked settings.luau exists and the TOML config is gone" {
    [ -f "${SETTINGS}" ]
    [ ! -e "${OMNIWM}/settings.toml" ]
    [ ! -e "${OMNIWM}/shell/shell.toml" ]
    [ ! -e "${OMNIWM}/shell/themes/menubar.toml" ]
    [ ! -e "${OMNIWM}/shell/widgets/workspaces/settings.toml" ]
}

@test "tracked settings.luau is a strict typed settings table" {
    [ "$(head -n 1 "${SETTINGS}")" = '--!strict' ]
    grep -Fxq 'local settings: OmniWMSettings = {' "${SETTINGS}"
    [ "$(tail -n 1 "${SETTINGS}")" = 'return settings' ]
}

@test "tracked settings.luau has no monitors ranking rows" {
    run ! grep -Eq '^    monitors = |ranking = ' "${SETTINGS}"
}

@test "tracked settings.luau has no routing arrangement rows" {
    run _top_block "${SETTINGS}" routing
    [[ "${output}" == *'        arrangements = {},'* ]] || { echo "${output}"; return 1; }
}

@test "tracked settings.luau has no displayUUID, monitorDisplayUUID or displayId keys" {
    run ! grep -Eiq 'displayUUID|displayId' "${SETTINGS}"
}

@test "tracked settings.luau keeps macOS routing and the workspace roles" {
    _top_block "${SETTINGS}" routing | grep -Fxq '        mode = "macOS",'
    grep -Fxq '                type = "main",' "${SETTINGS}"
    grep -Fxq '                type = "secondary",' "${SETTINGS}"
    grep -Fxq '                type = "tertiary",' "${SETTINGS}"
}

@test "tracked settings.luau has the settled values (menu bar icon and workspace name, workspace bar on, Amphetamine stays)" {
    _top_block "${SETTINGS}" statusBar | grep -Fxq '        showIcon = true,'
    _top_block "${SETTINGS}" statusBar | grep -Fxq '        showWorkspaceName = true,'
    _top_block "${SETTINGS}" general | grep -Fxq '        preventSleepEnabled = false,'
    _top_block "${SETTINGS}" hiddenBar | grep -Fxq '        enabled = false,'
    _top_block "${SETTINGS}" workspaceBar | grep -Fxq '        enabled = true,'
}

# _luau_syntax_check <file>... — parse/compile only (luau-compile --mode null);
# it needs none of the OmniWM globals, so a settings, config, theme or widget file
# is checked as is. Prints the compiler's error and fails on a syntax error.
_luau_syntax_check() {
    luau-compile --null "$@"
}

@test "every tracked OmniWM Luau file compiles (syntax check with luau-compile)" {
    command -v luau-compile >/dev/null 2>&1 || skip "luau-compile not installed"
    files="$(find "${OMNIWM}" -type f -name '*.luau' | sort)"
    [ "$(printf '%s\n' "${files}" | wc -l | tr -d ' ')" -eq 7 ]
    # shellcheck disable=SC2086 # one argument per file; the paths hold no spaces
    run _luau_syntax_check ${files}
    [ "${status}" -eq 0 ] || { echo "${output}"; return 1; }
}

@test "the luau syntax check catches a syntax error" {
    command -v luau-compile >/dev/null 2>&1 || skip "luau-compile not installed"
    cp "${INIT}" "${BATS_TEST_TMPDIR}/broken.luau"
    printf 'local broken =\n' >> "${BATS_TEST_TMPDIR}/broken.luau"
    run _luau_syntax_check "${BATS_TEST_TMPDIR}/broken.luau"
    [ "${status}" -ne 0 ]
    [[ "${output}" == *'SyntaxError'* ]] || { echo "${output}"; return 1; }
}

# --- no personal data ---------------------------------------------------------

@test "tracked OmniWM files hold no absolute home paths or secrets" {
    [ -d "${OMNIWM}" ]
    run ! grep -rEq '/Users/|/home/[a-z]|(api[_-]?key|secret|token|password)[[:space:]]*=' "${OMNIWM}"
}

@test "the tracked OmniWM files are settings.luau, init.luau and the workspace bar's shell files" {
    # tracked and not-yet-tracked (non-ignored) files, so a stray shell/ file shows up too
    run git -C "${REPO_ROOT_REAL}" ls-files --cached --others --exclude-standard -- content/home/.config/omniwm
    [ "${status}" -eq 0 ]
    actual="$(printf '%s\n' "${output}" | while read -r f; do [ -e "${REPO_ROOT_REAL}/${f}" ] && echo "${f}"; done | sort)"
    expected="$(printf '%s\n' \
        content/home/.config/omniwm/init.luau \
        content/home/.config/omniwm/settings.luau \
        content/home/.config/omniwm/shell/shell.luau \
        content/home/.config/omniwm/shell/themes/menubar.luau \
        content/home/.config/omniwm/shell/widgets/layout/init.luau \
        content/home/.config/omniwm/shell/widgets/workspaces/init.luau \
        content/home/.config/omniwm/shell/widgets/workspaces/settings.luau)"
    [ "${actual}" = "${expected}" ] || { echo "${actual}"; return 1; }
}

@test "the workspace bar shows the workspaces, the layout glyph and system stats below the menu bar" {
    grep -Fxq '            leading = { "workspaces" },' "${SHELL_CONFIG}"
    grep -Fxq '            center = {},' "${SHELL_CONFIG}"
    grep -Fxq '            trailing = { "layout", "system-stats" },' "${SHELL_CONFIG}"
    grep -Fxq '            theme = "menubar",' "${SHELL_CONFIG}"
    grep -Fxq '                position = "belowMenuBar",' "${SHELL_CONFIG}"
}

@test "the menubar theme is one white-text palette shared by both appearances" {
    theme="${OMNIWM}/shell/themes/menubar.luau"
    grep -Fxq 'local palette = {' "${theme}"
    grep -Fxq '    light = palette,' "${theme}"
    grep -Fxq '    dark = palette,' "${theme}"
    [ "$(grep -Fxc '    foreground = "#FFFFFF",' "${theme}")" -eq 1 ]
    run ! grep -Fxq '    light = {' "${theme}"
}

@test "the copied OmniWM shell files keep their GPL notice and say they were modified" {
    for f in shell/themes/menubar.luau shell/widgets/workspaces/init.luau; do
        grep -q 'SPDX-License-Identifier: GPL-2.0-only' "${OMNIWM}/${f}"
        grep -q 'Modified from OmniWM' "${OMNIWM}/${f}"
    done
    grep -q 'SPDX-License-Identifier: GPL-2.0-only' "${OMNIWM}/shell/widgets/workspaces/settings.luau"
}

@test "init.luau binds Ctrl+Opt+H/J/K/L to focus left/down/up/right" {
    [ -f "${INIT}" ]
    grep -Fxq 'omniwm.keymap.set("Control+Option+H", omniwm.cmd.focus("left"))' "${INIT}"
    grep -Fxq 'omniwm.keymap.set("Control+Option+J", omniwm.cmd.focus("down"))' "${INIT}"
    grep -Fxq 'omniwm.keymap.set("Control+Option+K", omniwm.cmd.focus("up"))' "${INIT}"
    grep -Fxq 'omniwm.keymap.set("Control+Option+L", omniwm.cmd.focus("right"))' "${INIT}"
}

@test "init.luau binds Ctrl+Opt+Shift+H/J/K/L to move left/down/up/right" {
    grep -Fxq 'omniwm.keymap.set("Control+Option+Shift+H", omniwm.cmd.move("left"))' "${INIT}"
    grep -Fxq 'omniwm.keymap.set("Control+Option+Shift+J", omniwm.cmd.move("down"))' "${INIT}"
    grep -Fxq 'omniwm.keymap.set("Control+Option+Shift+K", omniwm.cmd.move("up"))' "${INIT}"
    grep -Fxq 'omniwm.keymap.set("Control+Option+Shift+L", omniwm.cmd.move("right"))' "${INIT}"
}

@test "init.luau binds exactly the eight HJKL chords, every one on Ctrl+Opt" {
    [ "$(grep -c 'omniwm\.keymap\.set(' "${INIT}")" -eq 8 ]
    run sh -c "grep 'omniwm\\.keymap\\.set(' \"${INIT}\" | grep -v 'set(\"Control+Option+\\(Shift+\\)\\{0,1\\}[HJKL]\"'"
    [ -z "${output}" ] || { echo "${output}"; return 1; }
}

@test "settings.luau keeps the arrow-key focus and move hotkeys next to the HJKL chords" {
    for D in Left Down Up Right; do
        grep -Fxq "            binding = \"Control+Option+${D} Arrow\"," "${SETTINGS}"
        grep -Fxq "            binding = \"Control+Option+Shift+${D} Arrow\"," "${SETTINGS}"
    done
}

@test "the OmniWM init.luau link is macOS-only" {
    run _link_if '~/.config/omniwm/init.luau'
    [ "${status}" -eq 0 ]
    [[ "${output}" == *'[ "$(uname)" = Darwin ]'* ]] || { echo "${output}"; return 1; }
    grep -Fq 'path: content/home/.config/omniwm/init.luau' "${CONFIG}"
}

# --- Brewfile and links -------------------------------------------------------

@test "Brewfile installs OmniWM from the official cask, macOS only, with no tap" {
    grep -Fxq 'cask "omniwm" if OS.mac?' "${BREWFILE}"
    run ! grep -Fq 'omniwm' <(grep -E '^tap ' "${BREWFILE}")
}

@test "Brewfile installs luau (luau-compile, the syntax check of the tracked Luau files) with the test runner" {
    sed -n '/^# ── Test runner/,/^# ── Fonts/p' "${BREWFILE}" | grep -Fq 'brew "luau"'
}

@test "the OmniWM settings link is macOS-only like the other Darwin entries" {
    run _link_if '~/.config/omniwm/settings.luau'
    [ "${status}" -eq 0 ]
    [[ "${output}" == *'[ "$(uname)" = Darwin ]'* ]] || { echo "${output}"; return 1; }
    grep -Fq 'path: content/home/.config/omniwm/settings.luau' "${CONFIG}"
    run ! grep -Fq '.toml' <(grep -F 'omniwm' "${CONFIG}")
}

@test "the workspace bar files are linked on macOS only, OmniWM's own shell files never" {
    for target in shell/shell.luau shell/themes/menubar.luau shell/widgets/workspaces shell/widgets/layout; do
        run _link_if "~/.config/omniwm/${target}"
        [ "${status}" -eq 0 ]
        [[ "${output}" == *'[ "$(uname)" = Darwin ]'* ]] || { echo "${target}: ${output}"; return 1; }
    done
    run ! grep -Fq 'omniwm/shell/default' "${CONFIG}"
    run ! grep -Fq 'omniwm.d.luau' "${CONFIG}"
    run ! grep -Fq 'wallpaper' "${CONFIG}"
}

@test "the layout widget is linked to its tracked directory on macOS only" {
    run _link_if '~/.config/omniwm/shell/widgets/layout'
    [ "${status}" -eq 0 ]
    [[ "${output}" == *'[ "$(uname)" = Darwin ]'* ]] || { echo "${output}"; return 1; }
    grep -Fq 'path: content/home/.config/omniwm/shell/widgets/layout' "${CONFIG}"
    [ -f "${LAYOUT_WIDGET}" ]
}

@test "the layout widget sits before system-stats in the trailing group, on a bar without showLayout" {
    grep -Eq '^ +trailing = \{ "layout", "system-stats" \},$' "${SHELL_CONFIG}"
    _top_block "${SETTINGS}" statusBar | grep -Fxq '        showLayout = false,'
}

@test "init.luau publishes layout.<name> shell keys on layout.changed and workspace.active" {
    grep -Fq 'omniwm.dispatch("shell", "set", "layout." .. row.name, row.layout)' "${INIT}"
    grep -Fq 'omniwm.on("layout.changed", publish,' "${INIT}"
    grep -Fq 'omniwm.on("workspace.active", publish,' "${INIT}"
    [ "$(grep -c 'reads = { "workspaces", "details" }' "${INIT}")" -eq 2 ]
}

@test "init.luau registers the toggle-layout command for widgets, toggling the workspace layout" {
    grep -Fq 'omniwm.command("toggle-layout", function()' "${INIT}"
    grep -Fq 'omniwm.dispatch(omniwm.cmd.toggleWorkspaceLayout())' "${INIT}"
    grep -Fq '{ fromWidgets = true })' "${INIT}"
}

@test "the layout widget reads the layout.<workspace name> shell key and clicking it invokes toggle-layout" {
    grep -Fq 'ctx.data.vars["layout." .. workspace.id]' "${LAYOUT_WIDGET}"
    grep -Fq 'omniwm.invokeFlexCommand("toggle-layout")' "${LAYOUT_WIDGET}"
    grep -Fq 'onClick = function()' "${LAYOUT_WIDGET}"
}

@test "the layout key is the workspace name on both sides: init.luau publishes row.name, the widget reads the bar workspace id, and both files say they are equal" {
    rule='the bar workspace id (BarWorkspace.id) is the workspace name'
    publish_key="$(grep -o '"layout\." \.\. [a-z.]*' "${INIT}")"
    read_key="$(grep -o '"layout\." \.\. [a-z.]*' "${LAYOUT_WIDGET}")"
    [ "${publish_key}" = '"layout." .. row.name' ] || { echo "${publish_key}"; return 1; }
    [ "${read_key}" = '"layout." .. workspace.id' ] || { echo "${read_key}"; return 1; }
    grep -Fq -- "-- Key: the workspace name; ${rule}." "${INIT}"
    grep -Fq -- "-- Key: the workspace name; ${rule}." "${LAYOUT_WIDGET}"
    run ! grep -Fq 'layout.<workspace id>' "${INIT}" "${LAYOUT_WIDGET}" "${REPO_ROOT_REAL}/docs/tools.md"
}

@test "the shell.luau header mentions the layout widget" {
    head -n 3 "${SHELL_CONFIG}" | grep -Fq 'layout glyph (widgets/layout)'
}

@test "the layout widget says what spanIslands does and init.luau says visible or focused workspaces" {
    grep -Eq '^-- spanIslands' "${LAYOUT_WIDGET}"
    grep -Fq 'every visible or focused workspace' "${INIT}"
}

@test "the layout widget has the niri and dwindle glyphs and a tooltip for each" {
    grep -Fq 'niri = { name = "rectangle.split.3x1", help = ' "${LAYOUT_WIDGET}"
    grep -Fq 'dwindle = { name = "rectangle.split.2x2", help = ' "${LAYOUT_WIDGET}"
    grep -Fq 'help = symbol.help,' "${LAYOUT_WIDGET}"
}

@test "the tracked shell widgets do not call omniwm.l10n (removed in OmniWM 0.9.5)" {
    run ! grep -rn 'omniwm\.l10n' "${OMNIWM}/shell"
}

@test "settings.luau has every workspace on the niri layout" {
    [ "$(grep -c 'layoutType = ' "${SETTINGS}")" -ge 1 ]
    run ! grep -v 'layoutType = "niri",' <(grep 'layoutType = ' "${SETTINGS}")
}

@test "the OmniWM config directory is created before linking" {
    grep -Fxq '  - ~/.config/omniwm' "${CONFIG}"
}

# --- AeroSpace is gone --------------------------------------------------------

@test "AeroSpace is gone from the Brewfile and the dotbot config" {
    run ! grep -Fiq 'aerospace' "${BREWFILE}"
    run ! grep -Fiq 'nikitabobko' "${BREWFILE}"
    run ! grep -Fiq 'aerospace' "${CONFIG}"
}

@test "no AeroSpace config is left under content/" {
    run git -C "${REPO_ROOT_REAL}" ls-files --cached --others --exclude-standard -- content/home/.config/aerospace
    [ "${status}" -eq 0 ]
    [ -z "${output}" ] || { echo "${output}"; return 1; }
}

@test "every assigned OmniWM hotkey is on Ctrl+Opt" {
    # Keyboard bindings only; mouse modifiers live in their own keys. "Default"
    # is OmniWM's in-palette / in-overview key, not a global hotkey.
    grep -Eq '^ +binding = "Control\+Option\+' "${SETTINGS}"
    run sh -c "grep -E '^ +binding = ' \"${SETTINGS}\" | grep -v -e '\"Unassigned\"' -e '\"Default\"' -e '^ *binding = \"Control+Option+'"
    [ -z "${output}" ]
}
