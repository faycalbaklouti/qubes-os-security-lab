#!/bin/bash
set -u
L=/srv/lanes/RESUBMIT-CODE-core-admin-w2c
A=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-CODE-core-admin-w2c
S=$L/scratch/verify9
SC=/root/.omo/agent/skills/qubes-description-quality/tools/style-check
BASE=d6f47cb4
[ -e "$S" ] && { echo "scratch $S exists, stopping"; exit 2; }
mkdir -p "$S" && cd "$S" || exit 2
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ) $(git --version)"
git clone -q --bare --shared "$L/src/qubes-core-admin" repo.git
git -C repo.git fetch -q https://github.com/QubesOS/qubes-core-admin.git +refs/heads/main:refs/remotes/upstream/main
echo "upstream main: $(git -C repo.git rev-parse refs/remotes/upstream/main) ($(git -C repo.git log -1 --format=%cI refs/remotes/upstream/main))"
echo "base: $(git -C repo.git rev-parse $BASE^{commit})"
echo "touched by upstream since base: $(git -C repo.git diff --name-only $BASE refs/remotes/upstream/main -- qubes/api/admin.py qubes/api/misc.py qubes/backup.py qubes/tests/api_admin.py qubes/tests/api_misc.py qubes/tests/backup.py templates/libvirt/xen.xml qubes/tests/vm/qubesvm.py | tr '\n' ' ')"
for n in 1019 1021 1022 1023 1024; do
  echo
  echo "===== PR $n"
  scp -q "aws:$A/PR-$n/qubes-core-admin-$n-revision.bundle" "b$n.bundle" || { echo "scp failed"; continue; }
  echo "bundle sha256 $(sha256sum b$n.bundle | cut -c1-16) size $(stat -c %s b$n.bundle)"
  git -C repo.git bundle verify "../b$n.bundle" 2>&1 | tail -n 3
  git bundle list-heads "b$n.bundle"
  ref=$(git bundle list-heads "b$n.bundle" | awk 'NR==1{print $2}')
  git -C repo.git fetch -q "../b$n.bundle" "+$ref:refs/w2c/$n"
  h=refs/w2c/$n
  echo "head $(git -C repo.git rev-parse $h) tree $(git -C repo.git rev-parse $h^{tree})"
  echo "merge-base with base: $(git -C repo.git merge-base $BASE $h | cut -c1-8)"
  for c in $(git -C repo.git rev-list --reverse $BASE..$h); do
    echo "commit $(git -C repo.git log -1 --format='%h %an <%ae> | committer %cn <%ce> | %s' $c)"
    echo "  gpgsig headers: $(git -C repo.git cat-file commit $c | grep -c '^gpgsig') ; co-authored-by lines: $(git -C repo.git log -1 --format=%B $c | grep -ci 'co-authored-by') ; tree $(git -C repo.git rev-parse $c^{tree} | cut -c1-8)"
    git -C repo.git log -1 --format=%B $c > "msg-$c.txt"
    "$SC" --kind commit-msg --repo QubesOS/qubes-core-admin "msg-$c.txt" > "msgcheck-$c.txt" 2>&1; rc=$?
    echo "  style-check commit-msg rc=$rc FAIL=$(grep -c 'FAIL' msgcheck-$c.txt) WARN=$(grep -c 'WARN' msgcheck-$c.txt)"
  done
  echo "shortstat vs base: $(git -C repo.git diff --shortstat $BASE $h)"
  git -C repo.git merge-tree --write-tree refs/remotes/upstream/main $h > /dev/null 2>&1; echo "merge-tree into upstream main rc=$?"
  git -C repo.git worktree add -q --detach "../wt$n" $h
  "$SC" --kind shape --git "wt$n" --base $BASE --repo QubesOS/qubes-core-admin > "shape-$n.txt" 2>&1; rc=$?
  echo "style-check shape rc=$rc FAIL=$(grep -c 'FAIL' shape-$n.txt) WARN=$(grep -c 'WARN' shape-$n.txt)"
  grep -E 'FAIL|WARN' "shape-$n.txt" | cut -c1-220
done
echo
echo "end=$(date -u +%FT%TZ)"
