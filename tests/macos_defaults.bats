#!/usr/bin/env bats
# tests/macos_defaults.bats
# macos-defaults.sh turns off macOS's two input-source shortcuts (symbolic
# hotkeys 60 Ctrl+Space and 61 Ctrl+Opt+Space). Every case runs the script
# against PATH stubs (a fake `uname`, `defaults` and `activateSettings`) in a
# sandbox HOME, so the real user defaults are never read or written.

REPO_ROOT_REAL="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SCRIPT="${REPO_ROOT_REAL}/content/home/.config/dots/macos-defaults.sh"

# The value written for each hotkey: disabled, key kept, type standard.
_value() {
    printf '<dict><key>enabled</key><false/><key>value</key><dict><key>parameters</key><array><integer>32</integer><integer>49</integer><integer>%s</integer></array><key>type</key><string>standard</string></dict></dict>' "$1"
}

setup() {
    SANDBOX="$(mktemp -d)"
    export HOME="${SANDBOX}/home"
    BIN="${SANDBOX}/bin"
    STATE="${SANDBOX}/state"
    CALLS="${SANDBOX}/calls"
    mkdir -p "${HOME}" "${BIN}" "${STATE}"
    : > "${CALLS}"
    printf '1\n' > "${STATE}/hk60"
    printf '1\n' > "${STATE}/hk61"
    printf '1\n' > "${STATE}/hk64"

    printf '#!/bin/sh\necho Darwin\n' > "${BIN}/uname"
    # Fake `defaults`: logs every call; `read` prints the three hotkeys in the
    # real layout from the state files; `write -dict-add <id> <plist>` turns the
    # hotkey off when the plist says <false/>. fail_read / fail_write make it fail.
    cat > "${BIN}/defaults" <<STUB
#!/bin/sh
echo "defaults \$*" >> "${CALLS}"
case "\$1" in
read)
    [ -e "${STATE}/fail_read" ] && exit 1
    echo '{'
    for id in 60 61 64; do
        printf '    %s =     {\n        enabled = %s;\n        value =         {\n            parameters =             (\n                32,\n                49,\n                262144\n            );\n            type = standard;\n        };\n    };\n' "\$id" "\$(cat "${STATE}/hk\$id")"
    done
    echo '}'
    ;;
write)
    [ -e "${STATE}/fail_write" ] && exit 1
    case "\$6" in *'<false/>'*) echo 0 > "${STATE}/hk\$5" ;; esac
    ;;
esac
STUB
    printf '#!/bin/sh\necho "activateSettings $*" >> "%s"\n[ -e "%s/fail_activate" ] && exit 1\nexit 0\n' "${CALLS}" "${STATE}" > "${BIN}/activateSettings"
    chmod +x "${BIN}"/*
    export NO_COLOR=1
    export DOTS_ACTIVATE_SETTINGS="${BIN}/activateSettings"
}

teardown() {
    rm -rf "${SANDBOX}"
}

_run() { run env HOME="${HOME}" NO_COLOR=1 DOTS_ACTIVATE_SETTINGS="${DOTS_ACTIVATE_SETTINGS}" PATH="${BIN}:/usr/bin:/bin" sh "${SCRIPT}"; }

_has() { case "${output}" in *"$1"*) return 0 ;; esac; echo "missing: $1"; echo "output: ${output}"; return 1; }
_lacks() { case "${output}" in *"$1"*) echo "unexpected: $1"; return 1 ;; esac; return 0; }

_writes() { grep -c '^defaults write ' "${CALLS}" || true; }

@test "macos-defaults.sh writes hotkeys 60 and 61 off, keeping their keys, then applies the settings" {
    _run
    cat "${CALLS}"

    [ "${status}" -eq 0 ]
    grep -Fxq "defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 60 $(_value 262144)" "${CALLS}"
    grep -Fxq "defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 61 $(_value 786432)" "${CALLS}"
    [ "$(_writes)" -eq 2 ]
    [ "$(grep -c '^activateSettings -u$' "${CALLS}")" -eq 1 ]
    # activateSettings runs after the last write
    [ "$(tail -n 1 "${CALLS}")" = "activateSettings -u" ]
    [ "$(cat "${STATE}/hk60")" = 0 ]
    [ "$(cat "${STATE}/hk61")" = 0 ]
}

@test "macos-defaults.sh leaves every other symbolic hotkey alone" {
    _run

    [ "${status}" -eq 0 ]
    [ "$(cat "${STATE}/hk64")" = 1 ]
    if grep '^defaults write ' "${CALLS}" | grep -Ev -- '-dict-add (60|61) '; then
        echo "a write touched something other than 60 and 61"
        return 1
    fi
}

@test "macos-defaults.sh run twice writes nothing the second time and applies again" {
    _run
    [ "${status}" -eq 0 ]
    : > "${CALLS}"

    _run
    cat "${CALLS}"

    [ "${status}" -eq 0 ]
    [ "$(_writes)" -eq 0 ]
    [ "$(grep -c '^activateSettings -u$' "${CALLS}")" -eq 1 ]
    [ "$(cat "${STATE}/hk60")" = 0 ]
    [ "$(cat "${STATE}/hk61")" = 0 ]
}

@test "macos-defaults.sh writes only the hotkey that is still on" {
    printf '0\n' > "${STATE}/hk60"
    _run

    [ "${status}" -eq 0 ]
    [ "$(_writes)" -eq 1 ]
    grep -Fxq "defaults write com.apple.symbolichotkeys AppleSymbolicHotKeys -dict-add 61 $(_value 786432)" "${CALLS}"
    [ "$(grep -c '^activateSettings -u$' "${CALLS}")" -eq 1 ]
}

@test "macos-defaults.sh writes both when defaults cannot read the current state" {
    : > "${STATE}/fail_read"
    _run

    [ "${status}" -eq 0 ]
    [ "$(_writes)" -eq 2 ]
    [ "$(grep -c '^activateSettings -u$' "${CALLS}")" -eq 1 ]
}

@test "macos-defaults.sh does nothing and exits 0 on Linux" {
    printf '#!/bin/sh\necho Linux\n' > "${BIN}/uname"
    _run

    [ "${status}" -eq 0 ]
    [ -z "${output}" ]
    [ ! -s "${CALLS}" ]
}

@test "macos-defaults.sh warns and exits 0 when defaults write fails" {
    : > "${STATE}/fail_write"
    _run

    [ "${status}" -eq 0 ]
    _has "[WARN]"
    _has "60"
    _has "61"
    [ "$(cat "${STATE}/hk60")" = 1 ]
    [ "$(cat "${STATE}/hk61")" = 1 ]
}

@test "macos-defaults.sh warns and exits 0 when activateSettings fails" {
    : > "${STATE}/fail_activate"
    _run

    [ "${status}" -eq 0 ]
    _has "[WARN]"
    _has "activateSettings"
    [ "$(_writes)" -eq 2 ]
}

@test "macos-defaults.sh warns and exits 0 when activateSettings is missing" {
    rm "${BIN}/activateSettings"
    _run

    [ "${status}" -eq 0 ]
    _has "[WARN]"
    _has "activateSettings"
}

@test "install.conf.yaml runs macos-defaults.sh as its own non-fatal shell step on ./dots update" {
    conf="${REPO_ROOT_REAL}/config/install.conf.yaml"
    grep -Fq 'sh content/home/.config/dots/macos-defaults.sh || true' "${conf}"
    grep -B2 -F 'sh content/home/.config/dots/macos-defaults.sh' "${conf}" \
        | grep -Eq 'description: .*input-source shortcuts'
    # a step of its own, not folded into the duti one
    if grep -F 'duti-apply.sh' "${conf}" | grep -Fq 'macos-defaults'; then
        return 1
    fi
    duti_n="$(grep -n 'sh content/home/.config/dots/duti-apply.sh' "${conf}" | cut -d: -f1)"
    mac_n="$(grep -n 'sh content/home/.config/dots/macos-defaults.sh' "${conf}" | cut -d: -f1)"
    [ "${mac_n}" -gt "${duti_n}" ]
    [ $((mac_n - duti_n)) -lt 15 ]
}

@test "macos-defaults.sh retries activateSettings on the run after a failed apply" {
    : > "${STATE}/fail_activate"
    _run
    [ "${status}" -eq 0 ]
    rm "${STATE}/fail_activate"
    : > "${CALLS}"

    _run

    [ "${status}" -eq 0 ]
    [ "$(_writes)" -eq 0 ]
    [ "$(grep -c '^activateSettings -u$' "${CALLS}")" -eq 1 ]
}
