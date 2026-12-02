#!/bin/sh
# macos-defaults.sh — turn off macOS's two input-source shortcuts, so Ctrl+Space
# is free for apps and Ctrl+Opt+Space for OmniWM's command palette.
# The dotbot shell step of config/install.conf.yaml (./dots update) runs it
# (`|| true`). Run from anywhere; REPO_ROOT comes from this file's path.
#
# Sets symbolic hotkeys 60 (Ctrl+Space, "Select the previous input source") and
# 61 (Ctrl+Opt+Space, "Select next source in Input menu") in
# com.apple.symbolichotkeys to enabled = false, keeping each one's key and
# type = standard, then runs activateSettings -u so it applies without logging
# out. A hotkey that is already off is not written again; activateSettings
# runs on every macOS run, so a failed apply is retried. Every other symbolic
# hotkey is left as it was. Re-enable one in System Settings > Keyboard >
# Keyboard Shortcuts > Input Sources; it stays on until the next ./dots update.
#
# Does nothing and exits 0 when not on macOS. A failing defaults or
# activateSettings only warns on stderr and still exits 0 (non-fatal, like the
# duti step). DOTS_ACTIVATE_SETTINGS overrides the activateSettings path (tests).

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
export REPO_ROOT

# shellcheck source=src/lib/paths.sh
. "${REPO_ROOT}/src/lib/paths.sh"
# shellcheck source=src/lib/log.sh
. "${REPO_ROOT}/src/lib/log.sh"
# shellcheck source=src/lib/macos_defaults.sh
. "${REPO_ROOT}/src/lib/macos_defaults.sh"

[ "$(uname -s)" = Darwin ] || exit 0

ACTIVATE_SETTINGS="${DOTS_ACTIVATE_SETTINGS:-/System/Library/PrivateFrameworks/SystemAdministration.framework/Resources/activateSettings}"

# _hotkey_off <id> <modifier-mask>: enabled = false, key 32 (space), 49 (kVK_Space).
_hotkey_off() {
    defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add "${1}" \
        "<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>${2}</integer></array><key>type</key><string>standard</string></dict></dict>"
}

# _hotkey_ensure_off <id> <modifier-mask> <name>
#   Returns 0 when it wrote the hotkey (changed), 1 when it was already off,
#   2 when the write failed (after warning).
_hotkey_ensure_off() {
    if [ "$(macos_hotkey_enabled "${1}" 2>/dev/null)" = 0 ]; then
        return 1
    fi
    if _hotkey_off "${1}" "${2}"; then
        return 0
    fi
    log_warn "could not turn off symbolic hotkey ${1} (${3}) with defaults"
    return 2
}

_hotkey_ensure_off 60 262144 "Ctrl+Space" || true      # 262144: Control
_hotkey_ensure_off 61 786432 "Ctrl+Opt+Space" || true  # 786432: Control+Option

# Always apply (it only re-reads the preferences), so a run after a failed
# apply retries it.
"${ACTIVATE_SETTINGS}" -u >/dev/null 2>&1 \
    || log_warn "activateSettings -u failed; the input-source shortcuts apply after logging out and in"
exit 0
