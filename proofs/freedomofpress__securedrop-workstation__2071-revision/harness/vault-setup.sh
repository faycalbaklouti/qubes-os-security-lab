#!/bin/bash
# Runs in vault as user: loop-backed drives under /tmp/run, mounted by udisks under /run/media/user/
set -eu
mkdir -p /tmp/run
cd /tmp/run
for n in usbdisk usbdisk2 cle ext; do truncate -s 48M "$n.img"; done
/usr/sbin/mkfs.vfat -n "USB DISK" usbdisk.img >/dev/null
/usr/sbin/mkfs.vfat -n USBDISK usbdisk2.img >/dev/null
/usr/sbin/mkfs.ext4 -q -L "CLÉ" cle.img
/usr/sbin/mkfs.ext4 -q -L EXTDISK ext.img
: > devs
for n in usbdisk usbdisk2 cle ext; do
  dev=$(udisksctl loop-setup -f "/tmp/run/$n.img" | sed -n 's/.* as \(\/dev\/loop[0-9]*\)\.$/\1/p')
  echo "$n $dev" >> devs
  udisksctl mount -b "$dev"
done
sudo mkdir "/run/media/user/EXTDISK/$(printf 'a\033[1;31mRED')"
cat devs
findmnt -rn -o TARGET,SOURCE,FSTYPE | grep /run/media/user/
ls -b /run/media/user/EXTDISK/
