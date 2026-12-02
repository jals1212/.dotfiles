#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# tests/omniwm_config.bats
# OmniWM is installed from the official cask and only its settings.toml is
# tracked, under content/home/.config/omniwm/ (shell/ is managed by OmniWM and
# stays out of the repo). The tracked settings.toml must never carry
# display UUIDs: monitor ranking rows, routing arrangement rows and any
# displayUUID / monitorDisplayUUID / displayId key stay out of the repo.
# Pure file checks; nothing touches the real ~/.config/omniwm.

REPO_ROOT_REAL="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
OMNIWM="${REPO_ROOT_REAL}/content/home/.config/omniwm"
SETTINGS="${OMNIWM}/settings.toml"
CONFIG="${REPO_ROOT_REAL}/config/install.conf.yaml"
BREWFILE="${REPO_ROOT_REAL}/config/Brewfile"

# _link_if <destination> — the `if:` predicate of a dotbot link entry
# (entries are: destination, path, if).
_link_if() {
    grep -A2 -F "    ${1}:" "${CONFIG}" | grep -F 'if:'
}

# --- tracked settings.toml: no display UUIDs ----------------------------------

@test "tracked settings.toml exists" {
    [ -f "${SETTINGS}" ]
}

@test "tracked settings.toml has no monitors.ranking rows" {
    [ -f "${SETTINGS}" ]
    run ! grep -Eq '^\[\[?monitors\.ranking' "${SETTINGS}"
}

@test "tracked settings.toml has no routing.arrangements rows" {
    [ -f "${SETTINGS}" ]
    run ! grep -Eq '^\[\[?routing\.arrangements' "${SETTINGS}"
}

@test "tracked settings.toml has no displayUUID, monitorDisplayUUID or displayId keys" {
    [ -f "${SETTINGS}" ]
    run ! grep -Eiq '(displayUUID|monitorDisplayUUID|displayId)[[:space:]]*=' "${SETTINGS}"
    run ! grep -Eiq 'displayUUID|displayId' "${SETTINGS}"
}

@test "tracked settings.toml keeps macOS routing and the workspace roles" {
    grep -Fxq '[routing]' "${SETTINGS}"
    sed -n '/^\[routing\]$/,/^$/p' "${SETTINGS}" | grep -Fxq 'mode = "macOS"'
    grep -Fxq 'type = "main"' "${SETTINGS}"
    grep -Fxq 'type = "secondary"' "${SETTINGS}"
    grep -Fxq 'type = "tertiary"' "${SETTINGS}"
}

@test "tracked settings.toml parses as TOML" {
    command -v python3 >/dev/null 2>&1 || skip "python3 not installed"
    python3 -c 'import tomllib' 2>/dev/null || skip "python3 has no tomllib"
    run python3 -I -c 'import sys, tomllib
for path in sys.argv[1:]:
    with open(path, "rb") as f:
        tomllib.load(f)' \
        "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

@test "tracked settings.toml has the settled values (menu bar icon and workspace name, workspace bar off, Amphetamine stays)" {
    command -v python3 >/dev/null 2>&1 || skip "python3 not installed"
    python3 -c 'import tomllib' 2>/dev/null || skip "python3 has no tomllib"
    run python3 -I -c 'import sys, tomllib
with open(sys.argv[1], "rb") as f:
    s = tomllib.load(f)
assert s["statusBar"]["showIcon"] is True
assert s["statusBar"]["showWorkspaceName"] is True
assert s["general"]["preventSleepEnabled"] is False
assert s["hiddenBar"]["enabled"] is False
assert s["workspaceBar"]["enabled"] is True
# OmniWM refuses the file without routing.arrangements, so it stays, empty;
# a [monitors] table with only an empty ranking is reported as unrecognized.
assert "monitors" not in s
assert s["routing"]["arrangements"] == []' "${SETTINGS}"
    [ "${status}" -eq 0 ]
}

# --- no personal data ---------------------------------------------------------

@test "tracked OmniWM files hold no absolute home paths or secrets" {
    [ -d "${OMNIWM}" ]
    run ! grep -rEq '/Users/|/home/[a-z]|(api[_-]?key|secret|token|password)[[:space:]]*=' "${OMNIWM}"
}

@test "the tracked OmniWM files are settings.toml and the workspace bar's shell files" {
    # tracked and not-yet-tracked (non-ignored) files, so a stray shell/ file shows up too
    run git -C "${REPO_ROOT_REAL}" ls-files --cached --others --exclude-standard -- content/home/.config/omniwm
    [ "${status}" -eq 0 ]
    expected="$(printf '%s\n' \
        content/home/.config/omniwm/settings.toml \
        content/home/.config/omniwm/shell/shell.toml \
        content/home/.config/omniwm/shell/themes/menubar.toml \
        content/home/.config/omniwm/shell/widgets/workspaces/init.luau \
        content/home/.config/omniwm/shell/widgets/workspaces/settings.toml)"
    [ "$(printf '%s\n' "${output}" | sort)" = "${expected}" ] || { echo "${output}"; return 1; }
}

@test "the workspace bar shows only workspaces and system stats below the menu bar" {
    command -v python3 >/dev/null 2>&1 || skip "python3 not installed"
    python3 -c 'import tomllib' 2>/dev/null || skip "python3 has no tomllib"
    run python3 -c '
import sys, tomllib
with open(sys.argv[1], "rb") as f:
    p = tomllib.load(f)["profiles"]["default"]
assert p["leading"] == ["workspaces"] and p["center"] == [] and p["trailing"] == ["system-stats"]
assert p["theme"] == "menubar"
assert p["workspaceBar"]["position"] == "belowMenuBar"' "${OMNIWM}/shell/shell.toml"
    [ "${status}" -eq 0 ]
}

@test "the copied OmniWM shell files keep their GPL notice and say they were modified" {
    for f in shell/themes/menubar.toml shell/widgets/workspaces/init.luau; do
        grep -q 'SPDX-License-Identifier: GPL-2.0-only' "${OMNIWM}/${f}"
        grep -q 'Modified from OmniWM' "${OMNIWM}/${f}"
    done
}

# --- Brewfile and links -------------------------------------------------------

@test "Brewfile installs OmniWM from the official cask, macOS only, with no tap" {
    grep -Fxq 'cask "omniwm" if OS.mac?' "${BREWFILE}"
    run ! grep -Fq 'omniwm' <(grep -E '^tap ' "${BREWFILE}")
}

@test "the OmniWM settings link is macOS-only like the other Darwin entries" {
    run _link_if '~/.config/omniwm/settings.toml'
    [ "${status}" -eq 0 ]
    [[ "${output}" == *'[ "$(uname)" = Darwin ]'* ]] || { echo "${output}"; return 1; }
    grep -Fq 'path: content/home/.config/omniwm/settings.toml' "${CONFIG}"
}

@test "the workspace bar files are linked on macOS only, OmniWM's own shell files never" {
    for target in shell/shell.toml shell/themes/menubar.toml shell/widgets/workspaces; do
        run _link_if "~/.config/omniwm/${target}"
        [ "${status}" -eq 0 ]
        [[ "${output}" == *'[ "$(uname)" = Darwin ]'* ]] || { echo "${target}: ${output}"; return 1; }
    done
    run ! grep -Fq 'omniwm/shell/default' "${CONFIG}"
    run ! grep -Fq 'omniwm.d.luau' "${CONFIG}"
    run ! grep -Fq 'wallpaper.toml' "${CONFIG}"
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
    # Keyboard bindings only; mouse modifiers live in their own keys.
    run sh -c "grep -E '^binding = ' \"${SETTINGS}\" | grep -v -e '\"Unassigned\"' -e '^binding = \"Control+Option+'"
    [ -z "${output}" ]
}
