#!/usr/bin/env bats
bats_require_minimum_version 1.5.0
# tests/makefile_test_target.bats
# `make -f config/Makefile test` passes --jobs to bats only when `parallel` is
# GNU parallel (moreutils also ships a `parallel`, which bats cannot use), and
# runs the files one after another otherwise. Every case runs the real target
# with a PATH made only of shims in a temp dir: a `bats` that echoes its
# arguments, a `getconf` (fixed CPU count) and the `parallel` under test.

REPO_ROOT_REAL="$(cd "$(dirname "$BATS_TEST_FILENAME")/.." && pwd)"

setup() {
    SHIMS="${BATS_TEST_TMPDIR}/shims"
    mkdir -p "${SHIMS}"
    printf '#!/bin/sh\necho "bats $*"\n' > "${SHIMS}/bats"
    printf '#!/bin/sh\necho 6\n' > "${SHIMS}/getconf"
    chmod +x "${SHIMS}/bats" "${SHIMS}/getconf"
    # make, sh, head and grep are the only system tools the target uses; none is `parallel`
    for tool in make sh head grep; do
        ln -s "$(command -v "${tool}")" "${SHIMS}/${tool}"
    done
}

# _parallel_shim <version output> — a `parallel` whose --version prints the text.
_parallel_shim() {
    printf '#!/bin/sh\n[ "$1" = "--version" ] && { printf "%%s\\n" "%s"; exit 0; }\nexit 1\n' "$1" > "${SHIMS}/parallel"
    chmod +x "${SHIMS}/parallel"
}

_make_test() {
    cd "${REPO_ROOT_REAL}"
    # --no-print-directory: under CI this runs inside `make test`, and GNU make 4
    # then prints "Entering directory" lines around the recipe output.
    PATH="${SHIMS}" run make --no-print-directory -f config/Makefile test
}

@test "make test runs bats with --jobs when parallel is GNU parallel" {
    _parallel_shim 'GNU parallel 20240222'
    _make_test
    [ "${status}" -eq 0 ]
    [ "${output}" = 'bats --jobs 6 --no-parallelize-within-files tests/' ] || { echo "${output}"; return 1; }
}

@test "make test runs bats sequentially when parallel is the moreutils one" {
    _parallel_shim 'parallel from moreutils'
    _make_test
    [ "${status}" -eq 0 ]
    [ "${output}" = 'bats tests/' ] || { echo "${output}"; return 1; }
}

@test "make test runs bats sequentially when parallel rejects --version" {
    printf '#!/bin/sh\nexit 2\n' > "${SHIMS}/parallel"
    chmod +x "${SHIMS}/parallel"
    _make_test
    [ "${status}" -eq 0 ]
    [ "${output}" = 'bats tests/' ] || { echo "${output}"; return 1; }
}

@test "make test runs bats sequentially when there is no parallel" {
    [ ! -e "${SHIMS}/parallel" ]
    _make_test
    [ "${status}" -eq 0 ]
    [ "${output}" = 'bats tests/' ] || { echo "${output}"; return 1; }
}

@test "make test fails with an install hint when bats is missing" {
    unlink "${SHIMS}/bats"
    _make_test
    [ "${status}" -eq 2 ]
    [[ "${output}" == *'bats not installed'* ]] || { echo "${output}"; return 1; }
}
