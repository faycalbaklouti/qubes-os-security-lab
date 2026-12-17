#!/bin/bash
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
cd /srv/qubes-lab/forks/linux-next
if [ ! -d $L/build/linux-fix ]; then
  git worktree add --detach $L/build/linux-fix 3d13cb0c61f3a1385a5c422e296887a648d35c62 > /dev/null 2>&1
fi
cd $L/build/linux-fix
git checkout -q -- drivers/xen/privcmd.c
patch -p1 --no-backup-if-mismatch < $L/notes/privcmd-pv-ioreq-mapping.diff
git diff --stat
