#!/bin/bash
set -uo pipefail
L=/srv/qubes-lab/runs/completion-20261212/GX-privcmd-fix2
P=$(ls $L/out/*.patch)
cd $L/linux
{
echo "date_utc=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
echo "=== ls-remote ==="
git ls-remote https://github.com/torvalds/linux.git refs/heads/master
git ls-remote https://git.kernel.org/pub/scm/linux/kernel/git/xen/tip.git refs/heads/for-linus-7.5 refs/heads/linux-next
git fetch -q --depth=1 https://github.com/torvalds/linux.git master && git branch -f t-master FETCH_HEAD
git fetch -q --depth=1 https://git.kernel.org/pub/scm/linux/kernel/git/xen/tip.git for-linus-7.5 && git branch -f t-xen FETCH_HEAD
git fetch -q --depth=1 https://git.kernel.org/pub/scm/linux/kernel/git/xen/tip.git linux-next && git branch -f t-xennext FETCH_HEAD
for b in t-master t-xen t-xennext; do
  echo "=== git am on $b ($(git rev-parse --short=12 $b)) ==="
  git checkout -q --detach $b
  git -c user.name=x -c user.email=x@x am -q "$P" && echo "APPLIED OK: $(git log -1 --format=%s)"
  git am --abort 2>/dev/null
  git checkout -q fix2
done
} > $L/logs/git-am.log 2>&1
cat $L/logs/git-am.log
./scripts/checkpatch.pl --strict "$P" > $L/logs/checkpatch.log 2>&1; echo "checkpatch exit $?" >> $L/logs/checkpatch.log
cat $L/logs/checkpatch.log
./scripts/get_maintainer.pl "$P" > $L/logs/get_maintainer.log 2>&1; cat $L/logs/get_maintainer.log
