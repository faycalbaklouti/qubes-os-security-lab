#!/bin/bash
# Do both commits apply to the supported 2_1_X branch, and do the contrib/qubes tests pass there?
set -euo pipefail
F=/srv/lanes/SG-EXP-U48-01/work/fwupd
W=/srv/lanes/SG-EXP-U48-01/work
cd "$F"
git fetch -q origin +refs/heads/2_1_X:refs/remotes/origin/2_1_X
D="$W/b21x"
rm -rf "$D"
git worktree add -q --detach "$D" origin/2_1_X
cd "$D"
test "$(git rev-parse HEAD)" = "$(git -C "$F" rev-parse origin/2_1_X)"
echo "2_1_X at $(git rev-parse --short HEAD) ($(git log -1 --format=%cs HEAD))"
if git cherry-pick "$(git -C "$F" rev-parse qubes-metadata-signature~1)" "$(git -C "$F" rev-parse qubes-metadata-signature)" > /dev/null 2>&1; then
  echo "cherry-pick of both commits onto 2_1_X: clean"
  git log --format='  %h %s' -2
else
  echo "cherry-pick of both commits onto 2_1_X: conflict"
  git status --short | head
  git cherry-pick --abort
fi
rm -rf "$W/q2x"
cp -r "$D/contrib/qubes" "$W/q2x"
cd "$F"
git worktree remove --force "$D"
