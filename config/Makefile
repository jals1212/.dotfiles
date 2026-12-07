.PHONY: lint test

# Run from the repo root: make -f config/Makefile lint test
# CI (.github/workflows/ci.yml) runs these same two targets.
# test runs the bats files in parallel (one job per CPU) when GNU parallel is
# installed (Brewfile), and one after another otherwise (CI installs no parallel;
# moreutils also ships a `parallel`, which bats cannot use, so `parallel --version`
# must say GNU; tests/makefile_test_target.bats pins this).
# Tests inside one file stay sequential: some share BATS_FILE_TMPDIR fixtures.
# --jobs assumes cross-file isolation: a test file must not share state with another
# one outside its own BATS tmp dirs (BATS_TEST_TMPDIR, BATS_FILE_TMPDIR). Evidence:
# the sequential and the parallel run both pass 560/560.

# Own shell only: vendor/ is third-party submodules, node_modules/ is the dev
# tooling's (pnpm install), top-level dot-directories are tool
# state, and the palette fragments are sourced snippets with no shebang (so
# shellcheck cannot tell their dialect). src/install and dots have no .sh
# extension and are listed explicitly.
lint:
	@if ! command -v shellcheck >/dev/null 2>&1; then \
		echo "shellcheck not installed: install it to run lint (macOS: brew install shellcheck, Debian/Ubuntu: apt-get install shellcheck)" >&2; \
		exit 1; \
	fi
	@shellcheck --severity=warning dots src/install
	@find . \( -path ./vendor -o -path ./node_modules -o -path ./content/assets/palettes -o -path './.?*' \) -prune -o \
		-type f -name '*.sh' -exec shellcheck --severity=warning {} +

test:
	@if ! command -v bats >/dev/null 2>&1; then \
		echo "bats not installed: install it to run tests (macOS: brew install bats-core, Debian/Ubuntu: apt-get install bats)" >&2; \
		exit 1; \
	fi
	@if command -v parallel >/dev/null 2>&1 && parallel --version 2>/dev/null | head -n 1 | grep -q '^GNU parallel'; then \
		bats --jobs "$$(getconf _NPROCESSORS_ONLN 2>/dev/null || echo 4)" --no-parallelize-within-files tests/; \
	else \
		bats tests/; \
	fi
