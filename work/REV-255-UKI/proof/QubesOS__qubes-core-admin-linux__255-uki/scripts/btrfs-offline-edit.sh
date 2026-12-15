#!/bin/bash
# lab-only edits of the r255b Btrfs install, done offline from the lab host: Xen console on com1 (drop the
# installer's console=none), a root getty on the virtio console hvc1, and the test files in /root/r255files
set -u
VM=/srv/e2e/r255b/vm; W=/srv/qubes-lab/runs/REV-255-UKI
[ -f $VM/qemu.pid ] && kill "$(cat $VM/qemu.pid)" 2>/dev/null; sleep 3
sudo modprobe nbd max_part=16
N=""
for d in /dev/nbd1[0-5]; do [ "$(cat /sys/block/$(basename $d)/size)" = 0 ] && { N=$d; break; }; done
echo "nbd=$N"
sudo qemu-nbd -c $N $VM/r255b.qcow2
cleanup() { sync; sudo umount /tmp/r255b-boot /tmp/r255b-root 2>/dev/null; sudo cryptsetup luksClose r255b-root 2>/dev/null; sudo qemu-nbd -d $N >/dev/null; }
trap cleanup EXIT
sleep 3
ROOTP=$(lsblk -bnro NAME,SIZE,FSTYPE $N | awk '$3=="crypto_LUKS"{print $2, $1}' | sort -n | tail -1 | cut -d' ' -f2)
BOOTP=$(lsblk -bnro NAME,SIZE,FSTYPE $N | awk '$3=="ext4"{print $1}' | head -1)
echo -n LAB-PASSPHRASE | sudo cryptsetup luksOpen /dev/$ROOTP r255b-root --key-file -
mkdir -p /tmp/r255b-root /tmp/r255b-boot
sudo mount /dev/mapper/r255b-root /tmp/r255b-root
sudo mount /dev/$BOOTP /tmp/r255b-boot
R=/tmp/r255b-root/root
sudo sed -i 's/ console=none / /' $R/etc/default/grub /tmp/r255b-boot/grub2/grub.cfg
sudo grep -n -E '^GRUB_CMDLINE_XEN_DEFAULT' $R/etc/default/grub
sudo grep -c 'console=none' /tmp/r255b-boot/grub2/grub.cfg
sudo ln -sf /usr/lib/systemd/system/serial-getty@.service $R/etc/systemd/system/getty.target.wants/serial-getty@hvc1.service
sudo ls -la $R/etc/systemd/system/getty.target.wants/
sudo mkdir -p $R/root/r255files
sudo cp $W/build/r255files/* $R/root/r255files/
sudo ls -la $R/root/r255files/
echo EDIT_DONE
