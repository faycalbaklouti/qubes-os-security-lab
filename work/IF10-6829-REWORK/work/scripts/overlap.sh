#!/bin/bash
# IF10-6829-REWORK: does the fix still apply after each open qubes-core-admin PR that touches the same files,
# and does it cherry-pick onto release4.3? Arguments: the open PR numbers (from the GitHub API).
cd /srv/qubes-lab/runs/IF10-6829-REWORK/qubes-core-admin || exit 1
F=fix/hvm-stubdom-netvm-change
git fetch -q origin main release4.3
echo "== overlap $(date -u +%FT%TZ) main=$(git rev-parse --short origin/main) release4.3=$(git rev-parse --short origin/release4.3) fix=$(git rev-parse --short $F) (parent $(git rev-parse --short $F^))"
echo "open PRs given: $#"
for n in "$@"; do
  git fetch -q origin +refs/pull/$n/head:refs/remotes/pr/$n || continue
  b=$(git merge-base origin/main pr/$n) || continue
  files=$(git diff --name-only $b pr/$n -- qubes/vm/mix/net.py qubes/app.py qubes/tests/app.py qubes/tests/vm/mix/net.py | tr '\n' ' ')
  [ -n "$files" ] || continue
  if T=$(git merge-tree --write-tree origin/main pr/$n 2>/dev/null); then
    C=$(git commit-tree $T -p origin/main -p pr/$n -m "main + #$n")
    if git merge-tree --write-tree $C $F >/dev/null 2>&1; then r="the fix applies cleanly after it"; else r="the fix CONFLICTS after it"; fi
    echo "  #$n (${files% }): merges into main; $r"
  else
    echo "  #$n (${files% }): does not merge into current main by itself; not checked"
  fi
done
rm -rf ../wt-r43; git worktree add -q --detach ../wt-r43 origin/release4.3
if git -C ../wt-r43 -c user.name=check -c user.email=check@invalid cherry-pick $F >/dev/null 2>&1; then
  echo "cherry-pick onto release4.3: clean"
else
  echo "cherry-pick onto release4.3: conflict in $(git -C ../wt-r43 diff --name-only --diff-filter=U | tr '\n' ' ')"
fi
git worktree remove --force ../wt-r43
echo "release4.3 default_netvm handler also handles reset: $(git show origin/release4.3:qubes/app.py | grep -c '"property-pre-reset:default_netvm"') (v4.3.53: $(git show v4.3.53:qubes/app.py | grep -c '"property-pre-reset:default_netvm"'))"
echo "== overlap end $(date -u +%FT%TZ)"
