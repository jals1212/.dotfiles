#!/bin/sh
# rex-install.sh — install Rex.app (macOS) from its official DMG when it applies.
# One script for both callers, so the conditions cannot drift: the dotbot shell
# step of config/install.conf.yaml (./dots update) and the targeted install of
# ./dots components. Run from anywhere; REPO_ROOT comes from this file's path.
#
# Runs only on macOS, when the `rex` component is selected and Rex.app is not in
# the applications directory yet (/Applications; DOTS_REX_APPS_DIR overrides it,
# for tests). It reads the Sparkle appcast (DOTS_REX_APPCAST_URL overrides the
# official one), takes the first .dmg enclosure (it must live on
# https://blob.superlogical.com/), downloads it to a scratch directory, mounts
# it read-only, requires a code signature from Superlogical's Developer ID
# (Team ID AG92C3PT77) and the bundle id
# com.superlogical.rex, and copies Rex.app over. The image is always detached
# and the scratch directory removed. Rex.app brings its own `rex` CLI; it is not
# managed here. Unpinned: it installs whatever the stable appcast lists.
#
# Exit 0 when it ran or did not apply; 1 with a warning when it failed (the
# dotbot step ignores it with `|| true`, so an offline run still finishes;
# ./dots components reports it).

REPO_ROOT="$(cd "$(dirname "$0")/../../../.." && pwd)"
export REPO_ROOT

# shellcheck source=src/lib/paths.sh
. "${REPO_ROOT}/src/lib/paths.sh"
# shellcheck source=src/lib/log.sh
. "${REPO_ROOT}/src/lib/log.sh"
# shellcheck source=src/lib/theme.sh
. "${REPO_ROOT}/src/lib/theme.sh"
# shellcheck source=src/lib/components.sh
. "${REPO_ROOT}/src/lib/components.sh"

[ "$(uname -s)" = Darwin ] || exit 0
components_has rex || exit 0
_ri_app="$(components_rex_app_path)"
[ ! -e "${_ri_app}" ] || exit 0

_ri_appcast="${DOTS_REX_APPCAST_URL:-https://blob.superlogical.com/public/rex-app/stable/appcast.xml}"
_ri_host="https://blob.superlogical.com/"
_ri_tmp=""
_ri_mnt=""
_ri_stage=""

_ri_cleanup() {
    if [ -n "${_ri_mnt}" ]; then
        hdiutil detach "${_ri_mnt}" -quiet >/dev/null 2>&1 \
            || hdiutil detach "${_ri_mnt}" -force -quiet >/dev/null 2>&1
        _ri_mnt=""
    fi
    if [ -n "${_ri_stage}" ] && [ -d "${_ri_stage}" ]; then
        rm -rf -- "${_ri_stage}"
    fi
    if [ -n "${_ri_tmp}" ] && [ -d "${_ri_tmp}" ]; then
        rm -rf -- "${_ri_tmp}"
    fi
}

_ri_install() {
    _ri_tmp="$(mktemp -d "${TMPDIR:-/tmp}/dots-rex.XXXXXX")" || return 1

    _ri_xml="$(curl -fsSL --connect-timeout 10 --max-time 60 --proto '=https' --proto-redir '=https' "${_ri_appcast}")" || return 1
    # The first enclosure that names a .dmg (feeds spread attributes over lines).
    _ri_url="$(printf '%s\n' "${_ri_xml}" | tr '\n' ' ' | grep -o '<enclosure[^>]*>' \
        | sed -n 's/.* url="\([^"]*\.dmg\)".*/\1/p' | head -1)"
    case "${_ri_url}" in
        "${_ri_host}"?*) ;;
        *) return 1 ;;
    esac

    curl -fsSL --connect-timeout 10 --max-time 900 --proto '=https' --proto-redir '=https' -o "${_ri_tmp}/Rex.dmg" "${_ri_url}" || return 1

    mkdir -p "${_ri_tmp}/mnt" || return 1
    hdiutil attach -nobrowse -readonly -noautoopen -mountpoint "${_ri_tmp}/mnt" "${_ri_tmp}/Rex.dmg" >/dev/null || return 1
    _ri_mnt="${_ri_tmp}/mnt"

    _ri_src="${_ri_mnt}/Rex.app"
    [ -d "${_ri_src}" ] || return 1
    # Pinned to the vendor, not just any valid signature: Apple-anchored
    # (Developer ID), Rex's identifier and Superlogical's Team ID. curl sets no
    # quarantine flag, so Gatekeeper would never check this copy on launch.
    codesign --verify --deep --strict \
        -R='anchor apple generic and identifier "com.superlogical.rex" and certificate leaf[subject.OU] = "AG92C3PT77"' \
        "${_ri_src}" || return 1
    _ri_id="$(defaults read "${_ri_src}/Contents/Info" CFBundleIdentifier)" || return 1
    [ "${_ri_id}" = com.superlogical.rex ] || return 1

    # Copy beside the target first, then move it in: an interrupted copy never
    # leaves a half-written Rex.app that the next run would take as installed.
    _ri_stage="${_ri_app}.dots-new"
    rm -rf -- "${_ri_stage}"
    ditto "${_ri_src}" "${_ri_stage}" || return 1
    mv "${_ri_stage}" "${_ri_app}" || return 1
    _ri_stage=""
}

trap _ri_cleanup EXIT
trap 'exit 1' HUP INT TERM

if _ri_install; then
    printf 'Installed %s\n' "${_ri_app}"
    exit 0
fi
printf 'warning: the Rex installer failed\n' >&2
exit 1
