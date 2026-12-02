#!/bin/sh
# lib/macos_defaults.sh — macOS symbolic hotkeys (com.apple.symbolichotkeys)
# POSIX sh. Source this file; do not execute directly.
#
# Shared by content/home/.config/dots/macos-defaults.sh (turns the two
# input-source shortcuts off) and the doctor check, so both read the state the
# same way. Only reads; the writes live in the script.
#   60  Ctrl+Space      "Select the previous input source"      key 32,49,262144
#   61  Ctrl+Opt+Space  "Select next source in Input menu"      key 32,49,786432

# macos_hotkey_enabled <id>
#   Prints 1 (on) or 0 (off) for symbolic hotkey <id> and returns 0. Returns 1
#   when `defaults` is missing or fails, or the entry or its `enabled` flag is
#   not in the output, so callers treat "unreadable" like "on".
macos_hotkey_enabled() {
    _mhe_out="$(defaults read com.apple.symbolichotkeys AppleSymbolicHotKeys 2>/dev/null)" || return 1
    _mhe_val="$(printf '%s\n' "${_mhe_out}" | awk -v id="${1}" '
        $1 == id && $2 == "=" { in_entry = 1; next }
        in_entry && $1 ~ /^[0-9]+$/ && $2 == "=" { exit }
        in_entry && $1 == "enabled" { gsub(/[^01]/, "", $3); print $3; exit }
    ')"
    case "${_mhe_val}" in
        0|1) printf '%s\n' "${_mhe_val}"; return 0 ;;
    esac
    return 1
}
