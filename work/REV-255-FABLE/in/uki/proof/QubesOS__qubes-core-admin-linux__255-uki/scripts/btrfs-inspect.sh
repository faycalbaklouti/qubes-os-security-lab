#!/bin/bash
# read-only inspection of the r255b Btrfs install from the lab host
set -u
VM=/srv/e2e/r255b/vm
[ -f $VM/qemu.pid ] && kill "$(cat $VM/qemu.pid)" 2>/dev/null; sleep 4
sudo modprobe nbd max_part=16
N=""
for d in /dev/nbd1[0-5]; do [ "$(cat /sys/block/$(basename $d)/size)" = 0 ] && { N=$d; break; }; done
echo "nbd=$N"
sudo qemu-nbd -r -c $N $VM/r255b.qcow2
cleanup() { sudo umount /tmp/r255b-boot /tmp/r255b-root 2>/dev/null; sudo cryptsetup luksClose r255b-root 2>/dev/null; sudo qemu-nbd -d $N >/dev/null; }
trap cleanup EXIT
sleep 3; lsblk -o NAME,SIZE,FSTYPE $N
ROOTP=$(lsblk -bnro NAME,SIZE,FSTYPE $N | awk '$3=="crypto_LUKS"{print $2, $1}' | sort -n | tail -1 | cut -d' ' -f2)
BOOTP=$(lsblk -bnro NAME,SIZE,FSTYPE $N | awk '$3=="ext4"{print $1}' | head -1)
echo "root luks=<redacted> boot=$BOOTP"
echo -n LAB-PASSPHRASE | sudo cryptsetup luksOpen --readonly /dev/$ROOTP r255b-root --key-file -
mkdir -p /tmp/r255b-root /tmp/r255b-boot
sudo mount -o ro,rescue=nologreplay /dev/mapper/r255b-root /tmp/r255b-root || sudo mount -o ro,norecovery /dev/mapper/r255b-root /tmp/r255b-root; sudo dmesg | tail -5
sudo mount -o ro,noload /dev/$BOOTP /tmp/r255b-boot
sudo btrfs subvolume list /tmp/r255b-root
R=/tmp/r255b-root/root; [ -d $R/etc ] || R=/tmp/r255b-root
echo "root dir: $R"
sudo ls $R/root/ | head; sudo tail -20 $R/root/ks-post-r255b.log 2>&1
echo "== getty wants"; sudo ls $R/etc/systemd/system/getty.target.wants/ 2>&1
echo "== /etc/default/grub"; sudo cat $R/etc/default/grub
echo "== grub.cfg Xen lines"; sudo grep -n -E "multiboot2|module2|menuentry " /tmp/r255b-boot/grub2/grub.cfg | head -8 | cut -c1-200
sudo ls /tmp/r255b-boot | head -20
