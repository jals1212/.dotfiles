#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# tests/herdr_app_font.bats
# S2/S3/S4/S5: `./dots font` (font_apply, shared with `./dots update`) never
# reads, writes, replaces or re-links Herdr app's settings.json, whatever the
# file is and whether herdr-app is selected or not. The Herdr app font is the
# "font" value of the tracked content/home/.config/herdr-app/settings.json.
# Everything else `./dots font` does (ghostty font.conf, DOTS_FONT) is unchanged.
#
# Safety: sandbox HOME and XDG_CONFIG_HOME; uname is a stub on PATH (no brew);
# nothing reaches the host's ~/.config/herdr-app or the tracked repo file.

REPO_ROOT_REAL="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

setup() {
    SANDBOX="$(cd "$(mktemp -d)" && pwd -P)"
    export HOME="${SANDBOX}/home"
    unset XDG_CONFIG_HOME
    export XDG_STATE_HOME="${HOME}/.local/state"
    mkdir -p "${HOME}/.config/zsh" "${SANDBOX}/bin"
    export NO_COLOR=1
    LOCAL_ZSH="${HOME}/.config/zsh/local.zsh"
    FONT_CMD="${REPO_ROOT_REAL}/src/commands/font.sh"
    SETTINGS="${HOME}/.config/herdr-app/settings.json"
    printf '#!/bin/sh\nprintf "Linux\\n"\n' > "${SANDBOX}/bin/uname"
    chmod +x "${SANDBOX}/bin/uname"
    export PATH="${SANDBOX}/bin:${PATH}"
}

teardown() {
    rm -rf "${SANDBOX}"
}

# _select <ids...> — record the component selection machine-locally.
_select() {
    printf 'export DOTS_COMPONENTS="${DOTS_COMPONENTS:-%s}"\n' "$*" > "${LOCAL_ZSH}"
}

# _snapshot <path> — what <path> is: symlink target, file bytes, or absence.
_snapshot() {
    if [ -L "$1" ]; then
        printf 'link:%s\n' "$(readlink "$1")"
    elif [ -f "$1" ]; then
        printf 'file:%s\n' "$(cksum < "$1")"
    elif [ -e "$1" ]; then
        printf 'other\n'
    else
        printf 'absent\n'
    fi
}

# _tools_path — PATH of symlinks to every system tool except jq and python*.
_tools_path() {
    mkdir -p "${SANDBOX}/tools"
    for d in /usr/bin /bin /usr/sbin /sbin; do
        for f in "${d}"/*; do
            n="${f##*/}"
            case "${n}" in jq | python*) continue ;; esac
            [ -e "${SANDBOX}/tools/${n}" ] || ln -s "${f}" "${SANDBOX}/tools/${n}"
        done
    done
    cp "${SANDBOX}/bin/uname" "${SANDBOX}/tools/uname.stub" && mv -f "${SANDBOX}/tools/uname.stub" "${SANDBOX}/tools/uname"
    printf '%s' "${SANDBOX}/tools"
}

# _make_state <state> — put the settings.json in <state>, starting from scratch
# so no earlier state (a symlink, say) leaks in; the symlink points into a fake
# repo file under ${SANDBOX}/repo.
_make_state() {
    rm -rf "$(dirname "${SETTINGS}")" "${SANDBOX}/repo"
    case "$1" in
        symlink)
            mkdir -p "$(dirname "${SETTINGS}")" "${SANDBOX}/repo"
            printf '{"zoom": 1, "font": "JetBrainsMono Nerd Font"}\n' > "${SANDBOX}/repo/settings.json"
            ln -s "${SANDBOX}/repo/settings.json" "${SETTINGS}"
            ;;
        regular)
            mkdir -p "$(dirname "${SETTINGS}")"
            printf '{ "font" : "Mine",\n  "font_size":14 }\n' > "${SETTINGS}"
            ;;
        empty)
            mkdir -p "$(dirname "${SETTINGS}")"
            : > "${SETTINGS}"
            ;;
        invalid)
            mkdir -p "$(dirname "${SETTINGS}")"
            printf '{"font_size": 14,,}\n' > "${SETTINGS}"
            ;;
        missing) ;;
    esac
}

# _assert_untouched <state> <prefix>... — run `<prefix> sh dots font iosevka`
# (the prefix is `env`, optionally with a PATH=... assignment) and prove
# S2 (settings.json and the fake repo file identical, nothing created, no
# Herdr mention, exit 0) and S3 (ghostty font.conf and DOTS_FONT as before).
_assert_untouched() {
    _state="$1"
    shift
    _make_state "${_state}"
    _before="$(_snapshot "${SETTINGS}")"
    _repo_before="$(_snapshot "${SANDBOX}/repo/settings.json")"
    _dir_before="$(ls -A "$(dirname "${SETTINGS}")" 2>/dev/null || echo none)"

    run "$@" sh "${FONT_CMD}" iosevka
    [ "${status}" -eq 0 ]
    case "${output}" in *WARN* | *settings.json* | *Herdr*) echo "unexpected: ${output}"; return 1 ;; esac

    [ "$(_snapshot "${SETTINGS}")" = "${_before}" ]
    [ "$(_snapshot "${SANDBOX}/repo/settings.json")" = "${_repo_before}" ]
    [ "$(ls -A "$(dirname "${SETTINGS}")" 2>/dev/null || echo none)" = "${_dir_before}" ]
    [ "$(cat "${HOME}/.config/ghostty/font.conf")" = 'font-family = "IosevkaTerm NF"' ]
    grep -Fqx 'export DOTS_FONT="${DOTS_FONT:-iosevka}"' "${LOCAL_ZSH}"
}

@test "herdr-app selected, settings.json a symlink into a repo file: link and target untouched" {
    _select herdr-app
    _assert_untouched symlink env
    [ -L "${SETTINGS}" ]
    [ "$(readlink "${SETTINGS}")" = "${SANDBOX}/repo/settings.json" ]
    [ "$(cat "${SANDBOX}/repo/settings.json")" = '{"zoom": 1, "font": "JetBrainsMono Nerd Font"}' ]
    [ "$(ls "${SANDBOX}/repo")" = "settings.json" ]
}

@test "herdr-app selected, regular file: bytes unchanged" {
    _select herdr-app
    _assert_untouched regular env
    [ ! -L "${SETTINGS}" ]
}

@test "herdr-app selected, empty file: stays empty" {
    _select herdr-core herdr-app
    _assert_untouched empty env
    [ ! -s "${SETTINGS}" ]
}

@test "herdr-app selected, invalid JSON: unchanged and no warning" {
    _select herdr-app
    _assert_untouched invalid env
}

@test "herdr-app selected, missing file: no file and no directory created" {
    _select herdr-app
    _assert_untouched missing env
    [ ! -e "${HOME}/.config/herdr-app" ]
}

@test "herdr-app not selected: every state is left as it was" {
    _select tmux ghostty
    _assert_untouched symlink env
    [ -L "${SETTINGS}" ]
    _assert_untouched regular env
    [ -f "${SETTINGS}" ] && [ ! -L "${SETTINGS}" ]
    _assert_untouched empty env
    [ ! -s "${SETTINGS}" ] && [ ! -L "${SETTINGS}" ]
    _assert_untouched invalid env
    _assert_untouched missing env
    [ ! -e "${HOME}/.config/herdr-app" ]
}

@test "nothing recorded: no settings.json and no directory" {
    _assert_untouched missing env
    [ ! -e "${HOME}/.config/herdr-app" ]
}

@test "XDG_CONFIG_HOME: neither that settings.json nor the home one is touched" {
    _select herdr-app
    export XDG_CONFIG_HOME="${SANDBOX}/xdg"
    mkdir -p "${XDG_CONFIG_HOME}/herdr-app"
    printf '{"font": "Mine"}\n' > "${XDG_CONFIG_HOME}/herdr-app/settings.json"
    _before="$(_snapshot "${XDG_CONFIG_HOME}/herdr-app/settings.json")"

    run sh "${FONT_CMD}" iosevka
    [ "${status}" -eq 0 ]
    [ "$(_snapshot "${XDG_CONFIG_HOME}/herdr-app/settings.json")" = "${_before}" ]
    [ ! -e "${SETTINGS}" ]
    [ ! -e "${HOME}/.config/herdr-app" ]
    [ "$(ls "${XDG_CONFIG_HOME}/herdr-app")" = "settings.json" ]
}

@test "XDG_CONFIG_HOME without a settings.json: none is created" {
    _select herdr-app
    export XDG_CONFIG_HOME="${SANDBOX}/xdg"
    run sh "${FONT_CMD}" iosevka
    [ "${status}" -eq 0 ]
    [ ! -e "${SANDBOX}/xdg/herdr-app" ]
}

@test "without jq and python3 there is no warning: Herdr app needs neither" {
    _select herdr-app
    _assert_untouched regular env PATH="$(_tools_path)"
}

@test "switching the font twice still leaves settings.json alone" {
    _select herdr-app
    _make_state symlink
    _before="$(_snapshot "${SETTINGS}")"
    run sh "${FONT_CMD}" iosevka
    [ "${status}" -eq 0 ]
    run sh "${FONT_CMD}" jetbrains-mono
    [ "${status}" -eq 0 ]
    [ "$(_snapshot "${SETTINGS}")" = "${_before}" ]
    [ "$(cat "${SANDBOX}/repo/settings.json")" = '{"zoom": 1, "font": "JetBrainsMono Nerd Font"}' ]
    [ "$(cat "${HOME}/.config/ghostty/font.conf")" = 'font-family = "JetBrainsMono Nerd Font"' ]
    grep -Fqx 'export DOTS_FONT="${DOTS_FONT:-jetbrains-mono}"' "${LOCAL_ZSH}"
}

@test "an unknown font is still rejected with the same message and exit code" {
    _select herdr-app
    run sh "${FONT_CMD}" comic
    [ "${status}" -eq 1 ]
    case "${output}" in *"Unknown font 'comic'. Supported: jetbrains-mono iosevka"*) ;; *) echo "${output}"; return 1 ;; esac
    [ ! -e "${HOME}/.config/ghostty/font.conf" ]
    [ ! -e "${HOME}/.config/herdr-app" ]
}

@test "the tracked Herdr app settings.json carries the font the docs name" {
    grep -Fq '"font": "JetBrainsMono Nerd Font"' "${REPO_ROOT_REAL}/content/home/.config/herdr-app/settings.json"
}

@test "help, README and docs say the Herdr app font is the tracked settings.json value" {
    run sh "${FONT_CMD}" --help
    [ "${status}" -eq 0 ]
    case "${output}" in *"content/home/.config/herdr-app/settings.json"*) ;; *) echo "${output}"; return 1 ;; esac
    case "${output}" in *'"font"'*) ;; *) echo "${output}"; return 1 ;; esac
    case "${output}" in *"does not touch"*) ;; *) echo "${output}"; return 1 ;; esac
    case "${output}" in *"jq or python3"* | *"reloads that file"*) echo "stale help: ${output}"; return 1 ;; esac
    for doc in README.md docs/install.md; do
        row="$(grep -F '| `./dots font <font>` |' "${REPO_ROOT_REAL}/${doc}")"
        case "${row}" in *"content/home/.config/herdr-app/settings.json"*) ;; *) echo "${doc}: ${row}"; return 1 ;; esac
        case "${row}" in *"jq"* | *"python3"* | *"reloads it live"* | *"also sets"*) echo "${doc} stale: ${row}"; return 1 ;; esac
    done
    # No other doc claims ./dots font sets the Herdr app font.
    run grep -nE 'font_herdr|Herdr reloads|reloads it live|also written as `font`' \
        "${REPO_ROOT_REAL}/README.md" "${REPO_ROOT_REAL}"/docs/*.md
    [ "${status}" -eq 1 ]
}

@test "the Herdr app font helpers are gone from lib/font.sh" {
    run grep -nE 'font_herdr|_font_herdr|components_has|settings_path|jq|python3|log_warn.*Herdr' "${REPO_ROOT_REAL}/src/lib/font.sh"
    [ "${status}" -eq 1 ]
}

@test "update still runs font_apply" {
    grep -q '^font_apply "${_active_font}"' "${REPO_ROOT_REAL}/src/commands/update.sh"
}
