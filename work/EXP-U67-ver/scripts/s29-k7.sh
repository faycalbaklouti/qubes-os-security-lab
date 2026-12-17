#!/bin/bash
set -u
V=/srv/qubes-lab/runs/completion-20261212/EXP-U67-ver
K=7.0.0-1021-aws
exec > >(tee $V/logs/13-k7-prep.log) 2>&1
date -u +%FT%TZ; hostname; cat /proc/sys/kernel/random/boot_id
sudo -n cat /boot/vmlinuz-$K > $V/lab/vmlinuz-k7
sha256sum $V/lab/vmlinuz-k7; file $V/lab/vmlinuz-k7 | cut -c1-160
[ -d $V/lab/initramfs-k7 ] && chmod -R u+w $V/lab/initramfs-k7
rm -rf $V/lab/initramfs-k7
cp -a $V/lab/initramfs $V/lab/initramfs-k7
chmod -R u+w $V/lab/initramfs-k7
rm -f $V/lab/initramfs-k7/lib/xenmods/*.ko
for m in xen-evtchn xen-gntdev xen-gntalloc xen-privcmd; do zstd -q -d -c /lib/modules/$K/kernel/drivers/xen/$m.ko.zst > $V/lab/initramfs-k7/lib/xenmods/$m.ko; done
zstd -q -d -c /lib/modules/$K/kernel/drivers/xen/xenfs/xenfs.ko.zst > $V/lab/initramfs-k7/lib/xenmods/xenfs.ko
ls -la $V/lab/initramfs-k7/lib/xenmods/
(cd $V/lab/initramfs-k7 && find . | cpio -o -H newc --quiet | gzip -9 > $V/lab/initramfs-k7.cpio.gz)
sha256sum $V/lab/initramfs-k7.cpio.gz
zcat $V/lab/initramfs-k7.cpio.gz | cpio -it --quiet 2>/dev/null | grep -E "^(init|bin/busybox|usr/sbin/xl|lib/xenmods/.*|tests/.*)$"
