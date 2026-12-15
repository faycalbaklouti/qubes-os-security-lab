#!/bin/bash
# EXP-U7: unit tests before/after for both findings, on main and release4.3 worktrees (AWS host).
cd /srv/qubes-lab/runs/completion-20261212/EXP-U7/work || exit 1
T="qubes/tests/api_misc.py qubes/tests/vm/dispvm.py qubes/tests/vm/mix/dvmtemplate.py"
for b in main r43; do
  echo "=== $b: $(cd core-admin-$b && git log --oneline -1)"
  echo "--- $b AFTER (fix + new tests)"
  TAILN=6 nice ./admin-tests2.sh $PWD/core-admin-$b $T 2>&1 | tail -n 3
  ( cd core-admin-$b && git stash push -q -- qubes/api/misc.py qubes/vm/dispvm.py qubes/vm/mix/dvmtemplate.py )
  echo "--- $b BEFORE (new tests, unpatched code)"
  TAILN=12 nice ./admin-tests2.sh $PWD/core-admin-$b $T 2>&1 | grep -E "^(FAILED|ERROR)|passed|failed" | cut -c1-160
  ( cd core-admin-$b && git stash pop -q && git status --short | tr '\n' ' ' ); echo
done
