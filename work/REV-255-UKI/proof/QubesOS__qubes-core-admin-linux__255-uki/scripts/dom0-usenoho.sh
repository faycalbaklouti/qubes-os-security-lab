#!/bin/bash
# usenoho.sh <stock|patched|revert>: boot the no-hostonly initramfs that is inside that unified image through the
# normal Qubes GRUB entry: compare it byte for byte with the image's .ramdisk section, then put it in place of the
# 6.18.66-2 initramfs in /boot
set -euo pipefail
T=$1; D=/root/r255/uki-$T; K=/boot/initramfs-6.18.66-2.qubes.fc41.x86_64.img
objcopy -O binary --only-section=.ramdisk $D/uki.efi $D/ramdisk-from-uki.bin
N=$(stat -c %s $D/initramfs.img)
cmp -n $N $D/ramdisk-from-uki.bin $D/initramfs.img && echo "the first $N bytes of the .ramdisk section of uki-$T/uki.efi equal uki-$T/initramfs.img ($(stat -c %s $D/ramdisk-from-uki.bin) bytes in the section)"
cp $D/initramfs.img $K
sha256sum $D/uki.efi $D/initramfs.img $K
rm -f $D/ramdisk-from-uki.bin
