#!/bin/bash
set -u
B=/srv/lanes/EXP-U67-ver/build
exec > >(tee $B/s34-relbuild.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
rm -rf $B/src/x-rel && cp -a $B/src/x-4.19.6-9 $B/src/x-rel
cd $B/src/x-rel/xen && cp $B/shipped/root/boot/xen-4.19.6.config .config && make -s olddefconfig XEN_TARGET_ARCH=x86_64 > $B/build-x-rel-n.log 2>&1
grep -E "^# CONFIG_DEBUG is not set|^CONFIG_DEBUG=" .config
make -j16 XEN_TARGET_ARCH=x86_64 >> $B/build-x-rel-n.log 2>&1; echo "x-rel make-exit=$?"
mkdir -p $B/out/x-rel-n && cp xen.gz xen-syms .config $B/out/x-rel-n/ && sha256sum $B/out/x-rel-n/xen.gz
ssh aws 'mkdir -p /srv/qubes-lab/runs/completion-20261212/EXP-U67-ver/builds/x-rel-n' && scp -q $B/out/x-rel-n/xen.gz $B/out/x-rel-n/xen-syms $B/out/x-rel-n/.config aws:/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver/builds/x-rel-n/ && echo copied-x-rel
