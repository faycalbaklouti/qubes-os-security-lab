#!/bin/bash
# Fold the working-tree revision into the fix commit (src, spec) and the tests commit (test), with the new messages.
set -euo pipefail
F=/srv/lanes/SG-EXP-U48-01/work/fwupd
L=/srv/lanes/SG-EXP-U48-01/lane
V=/srv/lanes/SG-EXP-U48-01/work/venv
cd "$F"
test "$(git rev-parse --abbrev-ref HEAD)" = qubes-metadata-signature
"$V/bin/ruff" format contrib/qubes/ >/dev/null
"$V/bin/ruff" check contrib/qubes/
"$V/bin/ruff" format --check contrib/qubes/
echo "shortstat before: $(git diff --shortstat origin/main HEAD)"
FIX=$(git rev-parse HEAD~1)
TESTS=$(git rev-parse HEAD)
git add contrib/fwupd.spec.in contrib/qubes/src/fwupd_receive_updates.py
git commit -q --fixup="$FIX"
git add contrib/qubes/test/test_qubes_fwupdmgr.py
git commit -q --fixup="$TESTS"
test -z "$(git status --porcelain)"
GIT_SEQUENCE_EDITOR=: git rebase -q -i --autosquash origin/main
test "$(git rev-list --count origin/main..HEAD)" = 2
git checkout -q --detach HEAD~1
git commit -q --amend -F "$L/commit-fix.txt"
git cherry-pick -q qubes-metadata-signature
git commit -q --amend -F "$L/commit-tests.txt"
git branch -f qubes-metadata-signature HEAD
git checkout -q qubes-metadata-signature
test -z "$(git status --porcelain)"
git log --format='%h %an <%ae> | %s' origin/main..HEAD
echo "shortstat after: $(git diff --shortstat origin/main HEAD)"
git diff --numstat origin/main HEAD
echo "tree $(git rev-parse HEAD^{tree})"
