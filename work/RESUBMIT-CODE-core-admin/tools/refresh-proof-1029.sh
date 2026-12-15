#!/bin/bash
# usage: refresh-proof-1029.sh <final branch> <tested commit>
# Puts the final commit's patch and check results into the #1029 proof folder. The live logs and the
# build log stay: they belong to the tested commit, and tested-tree-vs-final.txt shows what differs.
set -eu
W=/srv/lanes/RESUBMIT-CODE-core-admin/work
R=$W/qubes-core-admin
B=$1; TESTED=$2
P=$W/proof-for-publish/QubesOS__qubes-core-admin__1029-r2
t=$(git -C "$R" rev-parse --short=8 "$B^{tree}")
A=$W/PR-1029/unit-arms-$t
CI=$W/PR-1029/ci-$t

rm -f "$P"/patch/0001-*.patch
git -C "$R" format-patch -1 --stdout "$B" > "$P/patch/0001-Refuse-netvm-change-while-the-stubdomain-has-a-vif.patch"

digest() {
  cat "$1/env.txt" "$1/exit-codes.txt"
  grep -E '^E  .*(AssertionError|QubesVMNotHaltedError)' "$1/tests.log" | head -2
  grep -E '^(FAILED|ERROR) ' "$1/tests.log" | sed 's/ - .*//'
  grep -E 'passed|failed' "$1/tests.log" | tail -1
}
cp "$A/arms.txt" "$P/checks/unit-arms.txt"
digest "$A/arm4-no-first-pass" > "$P/checks/unit-arm4-no-first-pass.txt"
digest "$A/arm5-no-running-check" > "$P/checks/unit-arm5-no-running-check.txt"
digest "$A/arm6-not-none-check" > "$P/checks/unit-arm6-not-none-check.txt"

rm -rf "$P/checks/ci-head"; mkdir -p "$P/checks/ci-head"
cp "$CI/env.txt" "$CI/exit-codes.txt" "$CI/failed-ids.txt" "$CI/versions.txt" "$P/checks/ci-head/"
{ grep -E 'passed|failed' "$CI/tests.log" | tail -1; tail -n 3 "$CI/pylint.log"; tail -n 1 "$CI/mypy.log"; tail -n 2 "$CI/black.log"; } > "$P/checks/ci-head/summary-line.txt"

{
  echo "tested commit $(git -C "$R" rev-parse "$TESTED") tree $(git -C "$R" rev-parse "$TESTED^{tree}") (the package of the live run was built from it)"
  echo "final commit  $(git -C "$R" rev-parse "$B") tree $(git -C "$R" rev-parse "$B^{tree}")"
  echo
  echo "git blob ids of the two changed files outside the tests:"
  for c in "$TESTED" "$B"; do git -C "$R" ls-tree "$c" qubes/app.py qubes/vm/mix/net.py | awk -v c="$(git -C "$R" rev-parse --short=8 "$c")" '{print "  " c, $3, $4}'; done
  echo
  echo "git diff --stat <tested> <final>:"
  git -C "$R" diff --stat "$TESTED" "$B" | sed 's/^/  /'
  echo
  echo "git diff <tested> <final>:"
  git -C "$R" diff "$TESTED" "$B"
} > "$P/checks/tested-tree-vs-final.txt"

( cd "$W/proof-for-publish" && bash "$W/tools/sanitize-proof.sh" "$(basename "$P")" )
