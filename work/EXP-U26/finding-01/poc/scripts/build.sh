#!/bin/bash
set -u
W=/srv/qubes-lab/runs/completion-20261212/EXP-U26
S=$W/src/xen-qubes-4.19.6-7
B=$W/build/qubes-rel
mkdir -p $B
cp $W/src/qubes-vmm-xen-r43/config $B/.config
cd $S/xen
echo "start $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
nice -n 19 make -s O=$B olddefconfig > $W/logs/03-build-olddefconfig.log 2>&1; echo "olddefconfig rc=$?"
nice -n 19 make -j16 O=$B > $W/logs/03-build-qubes-rel.log 2>&1; echo "build rc=$?"
ls -la $B/xen.gz $B/xen-syms 2>&1
sha256sum $B/xen.gz 2>&1
echo "end $(date -u +%FT%TZ)"
