#!/bin/bash
# Reproduce the before and after runs of the qubes-builderv2 defensive bundle.
#
# Usage: verify.sh [REPO]
#   REPO  qubes-builderv2 checkout with the bundle commits on top of BASE
#         (default: the working clone next to this directory)
#
# The "before" run checks out BASE and copies the new test files onto it.
# The "after" run checks out HEAD. Output goes to stdout, redirect it to
# verification.log.

set -u

OUT="$(cd "$(dirname "$0")" && pwd)"
REPO="${1:-$OUT/../work/qubes-builderv2}"
BASE="${BASE:-2dfa6e104f91eceb8e46bd37ed4d2a80be593f03}"
NEW_TESTS='git_tag or gpg_agent or winsign or source_hash or verify_local or copy_in_local'
TEST_FILES="tests/test_scripts.py tests/test_objects.py tests/test_installer.py"
CHANGED_PY="qubesbuilder/component.py qubesbuilder/plugins/fetch/__init__.py qubesbuilder/plugins/fetch/scripts/get-and-verify-source.py qubesbuilder/plugins/installer/__init__.py"
SHELL_FILES="rpc/qubesbuilder.WinSign.Sign rpc/qubesbuilder.WinSign.Timestamp"

REPO="$(cd "$REPO" && pwd)"
HEAD_SHA="$(git -C "$REPO" rev-parse HEAD)"
WORK="$(mktemp -d)"
trap 'git -C "$REPO" worktree remove --force "$WORK/before" 2>/dev/null; git -C "$REPO" worktree remove --force "$WORK/after" 2>/dev/null; rm -rf "$WORK"' EXIT

git -C "$REPO" worktree add -q --detach "$WORK/before" "$BASE"
git -C "$REPO" worktree add -q --detach "$WORK/after" "$HEAD_SHA"
for f in $TEST_FILES; do
    git -C "$REPO" show "$HEAD_SHA:$f" > "$WORK/before/$f"
done

echo "base:  $BASE"
echo "head:  $HEAD_SHA"
echo "tree:  $(git -C "$REPO" rev-parse "$HEAD_SHA^{tree}")"
echo "tools: $(python3 --version), $(python3 -m pytest --version 2>&1 | head -1), $(black --version | head -1), $(git --version), $(gpg --version | head -1), $(rpmkeys --version)"
echo

run_pytest() {
    # $1 = worktree, remaining args = pytest arguments
    local tree="$1"
    shift
    (cd "$tree" && timeout 1500 python3 -m pytest -q -p no:cacheprovider -W ignore "$@" 2>&1 \
        | grep -E '^(FAILED|ERROR) |^[0-9]+ (passed|failed)' )
}

echo "=== BEFORE: new tests on the base source (failures expected) ==="
run_pytest "$WORK/before" $TEST_FILES -k "$NEW_TESTS"
echo
echo "=== AFTER: new tests on the patched source (all must pass) ==="
run_pytest "$WORK/after" $TEST_FILES -k "$NEW_TESTS"
AFTER_NEW=$?
echo

echo "=== AFTER: complete modified test files ==="
echo "(failures also present on the base are docker image tests of test_installer.py)"
run_pytest "$WORK/after" $TEST_FILES
echo
echo "=== BASE: complete modified test files, for comparison ==="
for f in $TEST_FILES; do
    git -C "$REPO" show "$BASE:$f" > "$WORK/before/$f"
done
run_pytest "$WORK/before" $TEST_FILES
echo

echo "=== black -l80 --check on changed qubesbuilder files, as CI does (after) ==="
(cd "$WORK/after" && black -l80 --check $CHANGED_PY 2>&1 | tail -3)
echo
echo "=== mypy qubesbuilder: base then after ==="
(cd "$WORK/before" && mypy --install-types --non-interactive qubesbuilder 2>&1 | tail -3)
(cd "$WORK/after" && mypy --install-types --non-interactive qubesbuilder 2>&1 | tail -3)
echo
echo "=== bash -n and shellcheck on changed scripts (after) ==="
(cd "$WORK/after" && for f in $SHELL_FILES; do bash -n "$f" && echo "bash -n ok: $f"; done
 shellcheck -x -e SC1117 $SHELL_FILES && echo "shellcheck ok")
echo
echo "=== systemd-analyze verify qubes-pesign@.service: base then after ==="
for t in before after; do
    cp "$WORK/$t/rpc/qubes-pesign@.service" "$WORK/$t-pesign.service"
    echo "-- $t"
    systemd-analyze verify "$WORK/$t-pesign.service" 2>&1 | grep -i 'unknown key' | sed 's|^.*/||' | grep . || echo "no unknown key warnings"
done
echo
echo "=== diffstat BASE..HEAD ==="
git -C "$REPO" diff --shortstat "$BASE" "$HEAD_SHA"
git -C "$REPO" log --reverse --format='%h %s' "$BASE..$HEAD_SHA"
exit "$AFTER_NEW"
