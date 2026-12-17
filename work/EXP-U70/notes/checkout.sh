#!/bin/bash
set -u
L=/srv/qubes-lab/runs/completion-20261212/EXP-U70
mkdir -p $L/build
cd /srv/qubes-lab/forks/linux-next
echo "start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
# a worktree in the lane dir; blobs are fetched on demand from the blobless clone
if [ ! -d $L/build/linux ]; then
  nice -n 10 git worktree add --detach $L/build/linux 3d13cb0c61f3a1385a5c422e296887a648d35c62 2>&1 | tail -3
fi
git -C $L/build/linux log -1 --format='%H %s'
du -sh $L/build/linux
echo "done $(date -u +%FT%TZ)"
echo CHECKOUT_DONE
