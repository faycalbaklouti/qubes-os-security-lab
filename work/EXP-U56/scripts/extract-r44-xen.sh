#!/bin/sh
set -u
IMG=/srv/e2e/base/base-r44dev-20261214.qcow2
OUT=/srv/e2e/exp-u56-r44xen
MNT=/mnt/exp-u56-boot
mkdir -p "$OUT"
sudo modprobe nbd max_part=16
N=""
for i in 15 14 13 12 11 10 9 8; do
    if [ ! -e /sys/block/nbd$i/pid ]; then N=$i; break; fi
done
[ -n "$N" ] || { echo "EXTRACT-FAILED no free nbd"; exit 3; }
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) image $IMG sha256-file $(cut -d' ' -f1 /srv/e2e/base/base-r44dev-20261214.sha256 2>/dev/null) nbd$N"
sudo qemu-nbd --read-only --connect=/dev/nbd$N "$IMG"
sleep 3
sudo lsblk -o NAME,FSTYPE,SIZE,LABEL /dev/nbd$N
sudo mkdir -p "$MNT"
for p in /dev/nbd${N}p*; do
    if sudo mount -o ro,noload "$p" "$MNT" 2>/dev/null || sudo mount -o ro "$p" "$MNT" 2>/dev/null; then
        for f in "$MNT"/xen-*.gz "$MNT"/boot/xen-*.gz; do
            [ -f "$f" ] && { cp "$f" "$OUT/"; echo "found $p $f"; }
        done
        ls "$MNT"/xen-*.config "$MNT"/boot/xen-*.config 2>/dev/null | head -2 | while read c; do cp "$c" "$OUT/"; done
        sudo umount "$MNT"
    fi
done
sudo qemu-nbd --disconnect /dev/nbd$N
sudo rmdir "$MNT"
sha256sum "$OUT"/* 2>/dev/null
echo EXTRACT-END
