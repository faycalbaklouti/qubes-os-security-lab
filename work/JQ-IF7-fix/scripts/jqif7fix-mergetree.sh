#!/bin/bash
set -u
cd /var/tmp/jqif7-zfs/qubes-core-admin || exit 1
LOG=/var/tmp/jqif7-zfs/jqif7fix-logs/merge-tree.log
{
  echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%Y-%m-%dT%H:%M:%SZ) git=$(git --version)"
  echo "## v2=$(git rev-parse jqif7fix-v2) main=$(git rev-parse origin/main)"
  for n in 939 957 970; do
    git fetch -q origin "pull/$n/head:refs/remotes/pr/$n"
    echo "### PR #$n head $(git rev-parse "pr/$n")"
    git merge-tree --write-tree --name-only origin/main "pr/$n" > /dev/null 2>&1
    echo "PR #$n merged with main alone: exit=$? (0 = clean)"
    out=$(git merge-tree --write-tree --name-only jqif7fix-v2 "pr/$n" 2>&1)
    rc=$?
    echo "PR #$n merged with v2: exit=$rc (0 = clean)"
    [ "$rc" = 0 ] || echo "$out" | sed -n '2,20p'
  done
} > "$LOG" 2>&1
cat "$LOG"
