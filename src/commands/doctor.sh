#!/bin/sh
# commands/doctor.sh — run health checks via lib/doctor.sh
# POSIX sh. Invoked by the dots dispatcher or directly.

set -eu

# ---------------------------------------------------------------------------
# Help
# ---------------------------------------------------------------------------
if [ "${1:-}" = "--help" ] || [ "${1:-}" = "-h" ]; then
    printf 'dots doctor — run environment health checks\n\n'
    printf 'USAGE\n'
    printf '  ./dots doctor [--help|-h]\n\n'
    printf 'DESCRIPTION\n'
    printf '  Non-mutating health check over the local environment and deployed dotfiles.\n'
    printf '  Runs all check_* functions registered in lib/doctor.sh and prints a\n'
    printf '  PASS/FAIL/WARN/SKIP line for each. Exits 0 when all checks pass, 1 otherwise.\n\n'
    printf 'CHECK CATEGORIES\n'
    printf '  Commands present   : python3, brew, zsh, tmux, herdr, orb, docker,\n'
    printf '                       docker buildx, docker compose, nvim, git, jq\n'
    printf '  Submodules         : dotbot, plugins/dotbot-brew, plugins/dotbot-mise\n'
    printf '  Required symlinks  : home .zshenv, ZDOTDIR .zshenv/.zshrc/.zprofile,\n'
    printf '                       zsh fragments, nvim,\n'
    printf '                       tmux, ghostty, mise, starship, bat, fzf, eza\n'
    printf '  Theme symlinks     : bat, fzf/theme.sh, eza/theme.sh, lazygit, bottom,\n'
    printf '                       ghostty/themes/dots\n'
    printf '  Nvim theme         : dots-theme.lua link points at the active theme/flavor palette\n'
    printf '  Theme agreement    : all theme symlinks resolve to the same\n'
    printf '                       <theme>/<flavor>\n'
    printf '  Content markers    : tmux prefix C-a, ghostty theme = dots,\n'
    printf '                       bat theme config, fzf/eza entrypoints, Starship init\n'
    printf '  Tmux theme         : @themux_theme set from DOTS_THEME with a default\n'
    printf '  Slim manifest      : keys = {version, theme, flavor, prompt, applied_at};\n'
    printf '                       prompt/theme/flavor whitelisted; no legacy keys\n'
    printf '  Prompt fence       : starship.toml has one dots:theme fence + palette\n'
    printf '  Input sources (WARN): macOS shortcuts Ctrl+Space and Ctrl+Opt+Space are off\n'
    printf '                       (WARN, never FAIL, when one is on: run ./dots update)\n'
    printf '  Maintenance (WARN) : *.dotbot-backup.* older than 30 days\n\n'
    printf 'COMPONENTS\n'
    printf '  The tmux, herdr, ghostty, rex, tailscale, nvim, fresh and vscodium checks\n'
    printf '  (command, config link, theme link, markers, fence) are reported as\n'
    printf '  [SKIP] ... not selected, not FAIL, for components not selected with\n'
    printf '  ./dots components (herdr command: herdr-tui; fresh: command fresh;\n'
    printf '  tailscale: /Applications/Tailscale.app on macOS, command tailscale on\n'
    printf '  Linux; vscodium: duti config link, macOS).\n'
    printf '  On macOS, WARN (never FAIL) when the old brew formula tailscale is still\n'
    printf '  installed with tailscale selected: brew uninstall tailscale.\n'
    printf '  Nothing recorded, or none, selects nothing.\n\n'
    printf 'LINUX\n'
    printf '  macOS-only checks are reported as [SKIP] (not FAIL) when the host is not\n'
    printf '  macOS: orb, docker, docker buildx, docker compose, and the ghostty config,\n'
    printf '  theme link and theme marker, and the input-source shortcuts.\n\n'
    printf 'OPTIONS\n'
    printf '  --help, -h   Print this message and exit 0 without running checks.\n\n'
    printf 'EXAMPLES\n'
    printf '  ./dots doctor          # Run all checks\n'
    printf '  ./dots doctor --help   # Print usage\n'
    exit 0
fi

# ---------------------------------------------------------------------------
# Compute REPO_ROOT
# ---------------------------------------------------------------------------
REPO_ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
export REPO_ROOT

# ---------------------------------------------------------------------------
# Source base libs
# ---------------------------------------------------------------------------
# shellcheck source=src/lib/paths.sh
. "${REPO_ROOT}/src/lib/paths.sh"
# shellcheck source=src/lib/log.sh
. "$(path_src_lib log.sh)"
# shellcheck source=src/lib/detect.sh
. "$(path_src_lib detect.sh)"
# shellcheck source=src/lib/tui.sh
. "$(path_src_lib tui.sh)"

tui_start_timer
render_subcommand_banner "$(tui_subtitle_for doctor)"

# ---------------------------------------------------------------------------
# Source lib/doctor.sh (defines check_* functions and DOCTOR_CHECKS registry)
# ---------------------------------------------------------------------------
_doctor_lib="$(path_src_lib doctor.sh)"
if [ ! -f "${_doctor_lib}" ]; then
    log_error "lib/doctor.sh missing"
    exit 1
fi
# shellcheck disable=SC1090,SC1091
. "${_doctor_lib}"

# ---------------------------------------------------------------------------
# Discover and run all check_* functions
# ---------------------------------------------------------------------------
# lib/doctor.sh must define check_* functions.
# We enumerate them via a known list exported by that library.
# doctor.sh is expected to export DOCTOR_CHECKS as a space-separated list.

_pass=0
_fail=0

if [ -z "${DOCTOR_CHECKS:-}" ]; then
    log_error "lib/doctor.sh did not export DOCTOR_CHECKS. Check its implementation."
    exit 1
fi

for _check_fn in ${DOCTOR_CHECKS}; do
    if "${_check_fn}"; then
        _pass=$((_pass + 1))
    else
        _fail=$((_fail + 1))
    fi
done

_total=$((_pass + _fail))

if [ "${_fail}" -gt 0 ]; then
    exit 1
fi

log_success "Doctor complete" "${_pass}/${_total} checks passed"
exit 0
