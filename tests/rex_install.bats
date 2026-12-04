#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# tests/rex_install.bats
# content/home/.config/dots/rex-install.sh installs Rex.app from the official
# DMG named by the Sparkle appcast: macOS only, only when the `rex` component is
# selected, skipped when Rex.app is already installed. It checks the app's
# signature and bundle id before copying, always detaches the image and removes
# its scratch directory, and on failure warns and exits 1 (the dotbot step
# ignores it with `|| true`).
#
# Safety: sandbox HOME, TMPDIR and Applications dir (DOTS_REX_APPS_DIR); uname,
# curl, hdiutil, codesign, defaults and ditto are logging stubs first on a
# restricted PATH. Nothing reaches the network, a real disk image or
# /Applications.

REPO_ROOT_REAL="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"
SCRIPT="${REPO_ROOT_REAL}/content/home/.config/dots/rex-install.sh"
DMG_URL="https://blob.superlogical.com/public/rex-app/stable/Rex-1.0.0-2275.dmg"

setup() {
    SANDBOX="$(cd "$(mktemp -d)" && pwd -P)"
    export HOME="${SANDBOX}/home"
    APPS="${SANDBOX}/Applications"
    TMPD="${SANDBOX}/tmp"
    mkdir -p "${HOME}/.config/zsh" "${SANDBOX}/bin" "${APPS}" "${TMPD}"
    export NO_COLOR=1
    TOOL_LOG="${SANDBOX}/tools.log"
    export TOOL_LOG
    : > "${TOOL_LOG}"
    APPCAST_FILE="${SANDBOX}/appcast.xml"
    export APPCAST_FILE
    _appcast "${DMG_URL}"
    cat > "${SANDBOX}/bin/uname" <<'STUB'
#!/bin/sh
if [ $# -eq 0 ] || [ "$1" = "-s" ]; then printf '%s\n' "${FAKE_UNAME:-Darwin}"; exit 0; fi
exec /usr/bin/uname "$@"
STUB
    # curl: `-o <file>` writes a fake DMG there, anything else prints the appcast.
    cat > "${SANDBOX}/bin/curl" <<'STUB'
#!/bin/sh
printf 'curl %s\n' "$*" >> "${TOOL_LOG}"
[ -n "${CURL_FAIL:-}" ] && exit 22
out=""
prev=""
for a in "$@"; do
    [ "${prev}" = "-o" ] && out="${a}"
    prev="${a}"
done
if [ -n "${out}" ]; then
    [ -z "${DOWNLOAD_FAIL:-}" ] || exit 22
    printf 'dmg\n' > "${out}"
else
    cat "${APPCAST_FILE}"
fi
STUB
    # hdiutil: attach populates the -mountpoint with a Rex.app; detach is logged.
    cat > "${SANDBOX}/bin/hdiutil" <<'STUB'
#!/bin/sh
printf 'hdiutil %s\n' "$*" >> "${TOOL_LOG}"
case "$1" in
    attach)
        [ -z "${ATTACH_FAIL:-}" ] || exit 1
        mp=""
        prev=""
        for a in "$@"; do
            [ "${prev}" = "-mountpoint" ] && mp="${a}"
            prev="${a}"
        done
        mkdir -p "${mp}/Rex.app/Contents/MacOS"
        printf 'rex\n' > "${mp}/Rex.app/Contents/MacOS/Rex"
        ;;
esac
exit 0
STUB
    printf '#!/bin/sh\nprintf "codesign %%s\\n" "$*" >> "${TOOL_LOG}"\n[ -z "${CODESIGN_FAIL:-}" ]\n' > "${SANDBOX}/bin/codesign"
    printf '#!/bin/sh\nprintf "defaults %%s\\n" "$*" >> "${TOOL_LOG}"\nprintf "%%s\\n" "${BUNDLE_ID:-com.superlogical.rex}"\n' > "${SANDBOX}/bin/defaults"
    printf '#!/bin/sh\nprintf "ditto %%s\\n" "$*" >> "${TOOL_LOG}"\n[ -z "${DITTO_FAIL:-}" ] || exit 1\ncp -R "$1" "$2"\n' > "${SANDBOX}/bin/ditto"
    chmod +x "${SANDBOX}"/bin/*
    export PATH="${SANDBOX}/bin:/usr/bin:/bin:/usr/sbin:/sbin"
}

teardown() {
    rm -rf "${SANDBOX}"
}

_record() {
    printf 'export DOTS_COMPONENTS="${DOTS_COMPONENTS:-%s}"\n' "$*" > "${HOME}/.config/zsh/local.zsh"
}

# _appcast <enclosure url> — a Sparkle appcast whose first enclosure is <url>
# (spread over several lines, as feeds do).
_appcast() {
    cat > "${APPCAST_FILE}" <<EOF
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Rex</title>
    <item>
      <title>1.0.0</title>
      <enclosure
        url="$1"
        sparkle:version="2275"
        length="1234"
        type="application/octet-stream" />
    </item>
    <item>
      <enclosure url="https://blob.superlogical.com/public/rex-app/stable/Rex-0.9.dmg" length="1" />
    </item>
  </channel>
</rss>
EOF
}

# _install — run the installer with the sandbox applications dir and TMPDIR.
_install() {
    run --separate-stderr env HOME="${HOME}" TMPDIR="${TMPD}" DOTS_REX_APPS_DIR="${APPS}" \
        PATH="${PATH}" sh "${SCRIPT}"
}

_calls() { cat "${TOOL_LOG}"; }
_called() { grep -Fq -- "$1" "${TOOL_LOG}"; }
_not_called() { ! grep -Fq -- "$1" "${TOOL_LOG}"; }

# _clean — nothing is left behind: no Rex.app or staging in the applications
# dir, no scratch directory in TMPDIR.
_clean() {
    [ -z "$(ls -A "${APPS}")" ] || { echo "apps dir not empty: $(ls -A "${APPS}")"; return 1; }
    [ -z "$(ls -A "${TMPD}")" ] || { echo "scratch left: $(ls -A "${TMPD}")"; return 1; }
}

# ── Conditions ───────────────────────────────────────────────────────────────

@test "the installer script exists, is executable and is POSIX sh" {
    [ -x "${SCRIPT}" ]
    [ "$(head -1 "${SCRIPT}")" = "#!/bin/sh" ]
}

@test "when rex is not selected nothing runs: no network, no mount" {
    for sel in "" "none" "ghostty herdr-app"; do
        [ -z "${sel}" ] || _record ${sel}
        _install
        [ "${status}" -eq 0 ]
        [ "${stderr}" = "" ]
        [ "$(_calls)" = "" ]
    done
}

@test "on Linux nothing runs even with rex selected" {
    _record rex
    run --separate-stderr env FAKE_UNAME=Linux HOME="${HOME}" TMPDIR="${TMPD}" DOTS_REX_APPS_DIR="${APPS}" PATH="${PATH}" sh "${SCRIPT}"
    [ "${status}" -eq 0 ]
    [ "$(_calls)" = "" ]
    [ -z "$(ls -A "${APPS}")" ]
}

@test "an already installed Rex.app is left alone: no network" {
    _record rex
    mkdir -p "${APPS}/Rex.app/Contents"
    printf 'mine\n' > "${APPS}/Rex.app/Contents/marker"
    _install
    [ "${status}" -eq 0 ]
    [ "$(_calls)" = "" ]
    [ "$(cat "${APPS}/Rex.app/Contents/marker")" = "mine" ]
}

# ── Happy path ───────────────────────────────────────────────────────────────

@test "installs Rex.app from the appcast's first enclosure after verifying the signature and bundle id" {
    _record rex
    _install
    [ "${status}" -eq 0 ]
    [ "${stderr}" = "" ]
    [ -f "${APPS}/Rex.app/Contents/MacOS/Rex" ]
    _clean_extra="$(ls -A "${APPS}")"
    [ "${_clean_extra}" = "Rex.app" ]
    [ -z "$(ls -A "${TMPD}")" ]
    # appcast then DMG, bounded and https-only
    grep -Eq '^curl -fsSL --connect-timeout 10 --max-time [0-9]+ .*https://blob\.superlogical\.com/public/rex-app/stable/appcast\.xml$' "${TOOL_LOG}"
    grep -Eq "^curl .*--connect-timeout 10 --max-time [0-9]+ .*-o ${TMPD}/.*${DMG_URL}\$" "${TOOL_LOG}"
    _not_called "Rex-0.9.dmg"
    # redirects stay on https too, for both downloads
    [ "$(grep -c '^curl .*--proto =https --proto-redir =https ' "${TOOL_LOG}")" -eq 2 ]
    grep -Eq "^hdiutil attach .*-nobrowse .*-readonly .*-mountpoint ${TMPD}/[^ ]*/mnt " "${TOOL_LOG}"
    # signature pinned to the vendor: Apple-anchored, Rex's identifier, Superlogical's Team ID
    grep -Fq 'codesign --verify --deep --strict -R=anchor apple generic and identifier "com.superlogical.rex" and certificate leaf[subject.OU] = "AG92C3PT77" ' "${TOOL_LOG}"
    grep -Eq "^codesign --verify .* ${TMPD}/[^ ]*/mnt/Rex\.app\$" "${TOOL_LOG}"
    grep -Eq "^defaults read ${TMPD}/[^ ]*/mnt/Rex\.app/Contents/Info CFBundleIdentifier\$" "${TOOL_LOG}"
    grep -Eq "^ditto ${TMPD}/[^ ]*/mnt/Rex\.app ${APPS}/" "${TOOL_LOG}"
    grep -Eq "^hdiutil detach ${TMPD}/[^ ]*/mnt" "${TOOL_LOG}"
}

@test "the appcast URL can be overridden with DOTS_REX_APPCAST_URL" {
    _record rex
    run --separate-stderr env HOME="${HOME}" TMPDIR="${TMPD}" DOTS_REX_APPS_DIR="${APPS}" \
        DOTS_REX_APPCAST_URL="https://blob.superlogical.com/public/rex-app/beta/appcast.xml" \
        PATH="${PATH}" sh "${SCRIPT}"
    [ "${status}" -eq 0 ]
    _called "https://blob.superlogical.com/public/rex-app/beta/appcast.xml"
    [ -d "${APPS}/Rex.app" ]
}

# ── Failures only warn ──────────────────────────────────────────────────────

# _failed — the installer warned on stderr, exited 1 and left nothing behind.
_failed() {
    [ "${status}" -eq 1 ]
    [ "${stderr}" = "warning: the Rex installer failed" ]
    _clean
}

@test "an enclosure outside blob.superlogical.com is refused: nothing downloaded or mounted" {
    _record rex
    for url in "https://evil.example.com/Rex.dmg" \
        "http://blob.superlogical.com/public/Rex.dmg" \
        "https://blob.superlogical.com.evil.example.com/Rex.dmg"; do
        : > "${TOOL_LOG}"
        _appcast "${url}"
        _install
        _failed
        [ "$(grep -c '^curl' "${TOOL_LOG}")" -eq 1 ]
        _not_called "hdiutil"
        _not_called "ditto"
    done
}

@test "an appcast without a dmg enclosure fails" {
    _record rex
    printf '<rss><channel><item><enclosure url="https://blob.superlogical.com/x.zip" /></item></channel></rss>\n' > "${APPCAST_FILE}"
    _install
    _failed
    _not_called "hdiutil"
}

@test "an unreachable appcast fails" {
    _record rex
    CURL_FAIL=1 _install
    _failed
    _not_called "hdiutil"
}

@test "a failed DMG download fails and cleans up" {
    _record rex
    DOWNLOAD_FAIL=1 _install
    _failed
    _not_called "hdiutil"
}

@test "a failing signature check copies nothing and still detaches the image" {
    _record rex
    CODESIGN_FAIL=1 _install
    _failed
    _called "codesign --verify --deep --strict"
    _not_called "ditto"
    grep -Eq "^hdiutil detach " "${TOOL_LOG}"
}

@test "a different bundle id copies nothing and still detaches the image" {
    _record rex
    BUNDLE_ID=com.example.other _install
    _failed
    _not_called "ditto"
    grep -Eq "^hdiutil detach " "${TOOL_LOG}"
}

@test "a failing copy leaves no Rex.app, detaches and cleans up" {
    _record rex
    DITTO_FAIL=1 _install
    _failed
    grep -Eq "^hdiutil detach " "${TOOL_LOG}"
}

@test "a failing mount fails and cleans up" {
    _record rex
    ATTACH_FAIL=1 _install
    _failed
    _not_called "codesign"
}
