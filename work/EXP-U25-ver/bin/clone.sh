#!/bin/bash
# EXP-U25-ver: fresh upstream clones for code reading and builds
set -u
W=/srv/qubes-lab/runs/EXP-U25-ver
mkdir -p $W/src && cd $W/src || exit 1
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
for r in qubes-dist-upgrade qubes-core-admin-linux qubes-linux-utils qubes-core-admin qubes-lvm2 qubes-anaconda; do
  [ -d $r/.git ] || git clone -q https://github.com/QubesOS/$r $r
  echo "== $r HEAD $(git -C $r rev-parse HEAD) $(git -C $r log -1 --format='%cI %s')"
done
echo "== qubes-lvm2 branches"; git -C qubes-lvm2 branch -r | head -20
echo "== qubes-dist-upgrade tags"; git -C qubes-dist-upgrade tag --sort=-creatordate | head -5
echo "== qubes-core-admin-linux tags"; git -C qubes-core-admin-linux tag --sort=-creatordate | head -5
