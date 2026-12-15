#!/bin/bash
set -u
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
cd $LANE/work/qubes-core-admin
git fetch -q https://github.com/QubesOS/qubes-core-admin.git '+pull/1006/head:refs/remotes/pr/1006'
git reset -q --hard e4f81ba169bc; git clean -qfd
echo "pr/1006 head: $(git rev-parse --short=12 refs/remotes/pr/1006) merge-base: $(git merge-base e4f81ba169bc refs/remotes/pr/1006 | cut -c1-12)"
git log --format='  %h %an %aI %s' e4f81ba169bc..refs/remotes/pr/1006
git -c user.name=udr -c user.email=udr@localhost merge --no-edit refs/remotes/pr/1006 2>&1 | tail -6
git status --short | head -12
git diff > $LANE/raw/pr1006-merge-conflict.diff
echo "conflict diff lines: $(wc -l < $LANE/raw/pr1006-merge-conflict.diff)"
echo "conflict markers per file:"; grep -c '^<<<<<<<' qubes/qmemman/systemstate.py qubes/tools/qmemmand.py qubes/tests/qmemman.py 2>/dev/null
echo "=== conflict regions in systemstate.py (with line numbers)"
awk '/^<<<<<<< /{p=1} p{print FILENAME":"FNR": "$0} /^>>>>>>> /{p=0; print "-----"}' qubes/qmemman/systemstate.py | cut -c1-220 | head -150
git merge --abort
git reset -q --hard e4f81ba169bc
echo "=== what #1006 changes in qmemmand.py (auto-merged) near the new save/claim commands"
git diff e27c86b604ad refs/remotes/pr/1006 -- qubes/tools/qmemmand.py | head -120
