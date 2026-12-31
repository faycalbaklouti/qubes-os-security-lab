#!/bin/bash
# Re-creates the proof for the patch series in patches/ from pristine clones.
#
#   QUBES_REPOS_DIR=/path/with/the/four/repos ./verify.sh
#
# For each repository it applies the series with git am, checks that the
# resulting tree is the one in trees.json, and runs the tests in three arms:
#   base      the unpatched repository (new tests are not there yet)
#   patched   the whole series
#   reverted  the series with only the fixes taken back out, so the new
#             tests must fail
# Needs git, gcc with ASan/UBSan, pkg-config with icu-uc, python3, and a
# python with fido2 and pytest-asyncio (VERIFY_PYTHON; when unset and python3
# lacks them, a throwaway virtualenv is built with pip) plus pylint and mypy
# for the split-gpg2 lint.
#
# The qubes-app-u2f tests are always checked for pytest errors and for a
# non-zero number of collected tests, so a broken environment cannot pass.
set -u -o pipefail

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-splitgpg-u2f.XXXXXX)"
PY="${VERIFY_PYTHON:-python3}"
export GIT_AUTHOR_NAME=verify GIT_AUTHOR_EMAIL=verify@localhost
export GIT_COMMITTER_NAME=verify GIT_COMMITTER_EMAIL=verify@localhost
FAILED=0

say() { printf '\n=== %s\n' "$*"; }
# expect_pass LABEL CMD...   the command must succeed
expect_pass() {
    local label=$1; shift
    if "$@"; then echo "OK    $label"; else echo "FAIL  $label (expected to pass)"; FAILED=1; fi
}
# expect_fail LABEL CMD...   the command must fail
expect_fail() {
    local label=$1; shift
    if "$@"; then echo "FAIL  $label (expected to fail)"; FAILED=1; else echo "OK    $label (failed as expected)"; fi
}

# The u2f tests need fido2 and pytest-asyncio. Without VERIFY_PYTHON, build a
# virtualenv when python3 lacks them; with it, the interpreter must have them.
U2F_PY="$PY"
if ! "$U2F_PY" -c 'import fido2, pytest_asyncio' 2>/dev/null; then
    if [ -n "${VERIFY_PYTHON:-}" ]; then
        echo "FAIL  VERIFY_PYTHON=$VERIFY_PYTHON has no fido2 and pytest_asyncio"; exit 1
    fi
    python3 -m venv "$RUN/venv" \
        && "$RUN/venv/bin/pip" install -q fido2 pytest pytest-asyncio \
        || { echo "FAIL  cannot build a virtualenv with fido2 and pytest-asyncio"; exit 1; }
    U2F_PY="$RUN/venv/bin/python"
fi

json() { "$PY" -c 'import json,sys; d=json.load(open(sys.argv[1])); print(eval(sys.argv[2]))' "$OUT/trees.json" "$1"; }

# prepare REPO: $RUN/REPO/{base,patched,reverted}
prepare() {
    local repo=$1 base head_tree tree
    base="$(json "d['$repo']['base']")"
    head_tree="$(json "d['$repo']['tree']")"
    mkdir -p "$RUN/$repo"
    git clone -q --no-hardlinks "$REPOS_DIR/$repo" "$RUN/$repo/base" || exit 1
    git -C "$RUN/$repo/base" checkout -q "$base" || exit 1
    cp -a "$RUN/$repo/base" "$RUN/$repo/patched"
    git -C "$RUN/$repo/patched" am -q "$OUT"/patches/"$repo"/*.patch || exit 1
    tree="$(git -C "$RUN/$repo/patched" rev-parse 'HEAD^{tree}')"
    if [ "$tree" = "$head_tree" ]; then
        echo "OK    $repo: series applies to $base, tree $tree matches trees.json"
    else
        echo "FAIL  $repo: tree $tree differs from trees.json $head_tree"; FAILED=1
    fi
    # reverted: patched tree with every non-test file taken back to the base
    cp -a "$RUN/$repo/patched" "$RUN/$repo/reverted"
    git -C "$RUN/$repo/reverted" diff --name-only "$base" HEAD \
        | grep -Ev '(^|/)(tests?|test_[^/]*|test|validator-test)(\.|/|$)|test_server\.py' \
        | xargs git -C "$RUN/$repo/reverted" checkout -q "$base" --
}

say "qubes-app-linux-split-gpg"
R=qubes-app-linux-split-gpg
prepare $R
for arm in base patched reverted; do
    d="$RUN/$R/$arm"
    expect_pass "$R $arm: make -C src (-Werror)" make -s -C "$d/src"
done
expect_fail "$R base: harness" "$PY" "$OUT/harnesses/splitgpg_harness.py" "$RUN/$R/base"
expect_pass "$R patched: harness" "$PY" "$OUT/harnesses/splitgpg_harness.py" "$RUN/$R/patched"
expect_fail "$R reverted: harness" "$PY" "$OUT/harnesses/splitgpg_harness.py" "$RUN/$R/reverted"
echo "NOTE  $R: the dom0 integration tests in tests/splitgpg/tests.py need a Qubes test system and were not run"

say "qubes-app-linux-split-gpg2"
R=qubes-app-linux-split-gpg2
prepare $R
t() { (cd "$1" && timeout 120 python3 -m unittest splitgpg2.test_server.TC_Helpers -v 2>&1 | tail -n 12); }
for arm in base patched reverted; do
    echo "--- $arm"; t "$RUN/$R/$arm"
done
expect_pass "$R patched: TC_Helpers" bash -c "cd '$RUN/$R/patched' && timeout 120 python3 -m unittest splitgpg2.test_server.TC_Helpers >/dev/null 2>&1"
expect_fail "$R reverted: TC_Helpers" bash -c "cd '$RUN/$R/reverted' && timeout 120 python3 -m unittest splitgpg2.test_server.TC_Helpers >/dev/null 2>&1"
expect_pass "$R patched: pylint splitgpg2" bash -c "cd '$RUN/$R/patched' && pylint splitgpg2 >/dev/null 2>&1"
expect_pass "$R patched: mypy --strict splitgpg2" bash -c "cd '$RUN/$R/patched' && mypy --strict splitgpg2 >/dev/null 2>&1"

say "qubes-app-u2f"
R=qubes-app-u2f
prepare $R
# Runs pytest, stops the script if it exits with anything but 0 or 1 (errors,
# usage, interruption), prints no "error" in its summary, or collects no tests;
# then prints the failing tests.
failed_tests() {
    local out rc
    out="$(cd "$1" && timeout 200 "$U2F_PY" -m pytest -q -p no:cacheprovider qubesctap/tests 2>&1)"; rc=$?
    if [ "$rc" -gt 1 ] || ! grep -Eq '^=* ?[0-9]+ (passed|failed)' <<<"$out" \
            || grep -Eq '(^|, )[0-9]+ errors?( |,|$)|^ERROR ' <<<"$out"; then
        echo "FAIL  pytest in $1 exited $rc or collected nothing" >&2
        printf '%s\n' "$out" | tail -n 20 >&2
        return 1
    fi
    grep '^FAILED' <<<"$out" | sed 's/ - .*//' | sort
    return 0
}
for arm in base patched reverted; do
    failed_tests "$RUN/$R/$arm" > "$RUN/$R/$arm.failed" || { echo "FAIL  $R $arm: pytest did not run"; FAILED=1; }
    echo "--- $arm: failing tests"; cat "$RUN/$R/$arm.failed"
done
# test_systemd_notify fails on the base too (see the README)
grep -v test_systemd_notify "$RUN/$R/base.failed" > "$RUN/$R/base.new"
grep -v test_systemd_notify "$RUN/$R/patched.failed" > "$RUN/$R/patched.new"
grep -v test_systemd_notify "$RUN/$R/reverted.failed" > "$RUN/$R/reverted.new"
expect_pass "$R base: no failures besides test_systemd_notify" test ! -s "$RUN/$R/base.new"
expect_pass "$R patched: no failures besides test_systemd_notify" test ! -s "$RUN/$R/patched.new"
expect_pass "$R patched: no new failure compared to base" diff "$RUN/$R/base.failed" "$RUN/$R/patched.failed"
expect_pass "$R reverted: the new tests fail" test "$(wc -l < "$RUN/$R/reverted.new")" -eq 4

say "qubes-linux-utils"
R=qubes-linux-utils
prepare $R
for arm in base patched reverted; do
    d="$RUN/$R/$arm"
    if [ "$arm" = patched ]; then
        expect_pass "$R $arm: imgconverter tests" bash -c "cd '$d' && PYTHONPATH=imgconverter timeout 120 python3 -m unittest discover imgconverter -p test.py >/dev/null 2>&1"
        expect_pass "$R $arm: make -C qrexec-lib check" bash -c "make -s -C '$d/qrexec-lib' check NO_REBUILD_TABLE=1 >/dev/null 2>&1"
    elif [ "$arm" = reverted ]; then
        expect_fail "$R $arm: imgconverter tests" bash -c "cd '$d' && PYTHONPATH=imgconverter timeout 120 python3 -m unittest discover imgconverter -p test.py >/dev/null 2>&1"
        expect_fail "$R $arm: make -C qrexec-lib check" bash -c "make -s -C '$d/qrexec-lib' check NO_REBUILD_TABLE=1 >/dev/null 2>&1"
    fi
    # sanitizer harness
    lib="$d/qrexec-lib"
    gcc -g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined \
        -fno-sanitize-recover=undefined -I"$lib" -DQUBES_PURE_IMPLEMENTATION \
        "$OUT/harnesses/qrexec_lib_harness.c" "$lib/unpack.c" "$lib/copy-file.c" \
        "$lib/crc32.c" "$lib/ioall.c" "$lib/unicode.c" \
        $(pkg-config --cflags icu-uc) $(pkg-config --libs icu-uc) -o "$RUN/$R/harness-$arm" || { echo "FAIL  build harness $arm"; FAILED=1; continue; }
    for case in copy-eintr sanitize-exact-fit unpack-invalid-dir unpack-valid-dir; do
        if [ "$arm" = patched ]; then
            expect_pass "$R $arm: harness $case" "$RUN/$R/harness-$arm" "$case"
        else
            expect_fail "$R $arm: harness $case" "$RUN/$R/harness-$arm" "$case"
        fi
    done
done

say "result"
rm -rf "$RUN"
if [ "$FAILED" -eq 0 ]; then echo "ALL CHECKS PASSED"; else echo "SOME CHECKS FAILED"; fi
exit "$FAILED"
