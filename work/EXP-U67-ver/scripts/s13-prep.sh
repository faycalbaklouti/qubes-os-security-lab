#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
exec > >(tee $V/logs/12-lab-prep.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
mkdir -p $V/lab $V/runs $V/shipped/boot $V/poc
rm -rf $V/lab/initramfs
cp -a /srv/qubes-lab/runs/completion-20261212/EXP-U67/nested/initramfs $V/lab/initramfs
rm -f $V/lab/initramfs/tests/* $V/lab/initramfs/etc/xen/*.cfg
cp $V/poc/test-pv64-exp-u67-ver-cflush $V/poc/test-pv64-exp-u67-ver-cflush-ctl $V/lab/initramfs/tests/
cp $V/lab/init $V/lab/initramfs/init && chmod 755 $V/lab/initramfs/init
cp /srv/qubes-lab/runs/completion-20261212/EXP-U67/dom0-bundle/vmlinuz $V/lab/vmlinuz
(cd $V/lab/initramfs && find . | cpio -o -H newc --quiet | gzip -9 > $V/lab/initramfs.cpio.gz)
ls -la $V/lab $V/lab/initramfs/tests $V/shipped/boot
sha256sum $V/lab/vmlinuz $V/lab/initramfs.cpio.gz $V/shipped/boot/xen-4.19.6.gz $V/poc/* | sed "s|$V/||"
chmod +x $V/lab/run_one.sh
