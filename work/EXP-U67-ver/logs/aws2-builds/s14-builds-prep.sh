#!/bin/bash
set -u
B=/srv/lanes/EXP-U67-ver/build
exec > >(tee $B/s14-builds-prep.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
which flex bison python3 ld objcopy | tr '\n' ' '; echo
mkdir -p $B/src
rsync -a --delete --exclude /tools/ --exclude /docs/ --exclude /stubdom/ aws:/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver/src/x-4.19.6-9/ $B/src/x-4.19.6-9/
du -sh $B/src/x-4.19.6-9
ssh aws "git -C /srv/qubes-lab/runs/completion-20261212/EXP-U67-ver/src/xen.git show 5642a6055c" > $B/5642a6055c.patch
git -C $B/src/x-4.19.6-9 init -q 2>/dev/null; true
rm -rf $B/src/x-fix && cp -a $B/src/x-4.19.6-9 $B/src/x-fix
cd $B/src/x-fix && patch -p1 --dry-run < $B/5642a6055c.patch; echo "dry-run exit=$?"
diffstat $B/5642a6055c.patch 2>/dev/null || grep -E "^diff --git" $B/5642a6055c.patch
