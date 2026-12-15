#!/bin/bash
cd /srv/qubes-lab/runs/EXP-U27-ver/build/src
git branch -r | grep -i "release4" | tr '\n' ' '; echo
FIX=$(git rev-parse f1-main); echo "fix on main: $FIX (parent $(git rev-parse f1-main~1))"
for b in origin/release4.3; do
  git rev-parse -q --verify $b > /dev/null || { echo "$b: no such branch"; continue; }
  git checkout -q -f -B tmp-backport $b && git cherry-pick $FIX > /dev/null 2>&1 && echo "$b ($(git rev-parse --short $b)): cherry-pick clean" || { echo "$b: cherry-pick NOT clean"; git cherry-pick --abort 2>/dev/null; }
done
git checkout -q -f f1-main; git branch -q -D tmp-backport 2>/dev/null
git log -1 --format='%H%n%an <%ae>%n%s' f1-main
