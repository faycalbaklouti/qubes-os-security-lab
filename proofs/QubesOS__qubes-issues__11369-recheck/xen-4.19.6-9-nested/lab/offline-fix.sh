#!/bin/bash
set -euo pipefail
B=/srv/lab
VM=$B/vm
M=$B/mnt
NBD=/dev/nbd7
echo "offline-fix host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
if [ -f "$VM/qemu.pid" ] && kill -0 "$(cat "$VM/qemu.pid")" 2>/dev/null; then echo "VM still running" >&2; exit 1; fi
modprobe nbd max_part=8
[ "$(cat /sys/block/nbd7/size)" = 0 ] || { echo "nbd7 busy" >&2; exit 1; }
qemu-nbd --connect=$NBD "$VM/lab.qcow2"
sleep 2
partprobe $NBD || true
lsblk -o NAME,SIZE,FSTYPE $NBD
LUKS=$(blkid -t TYPE=crypto_LUKS -o device $NBD* | head -1)
BOOT=$(blkid -t TYPE=ext4 -o device $NBD* | head -1)
echo "luks=$LUKS boot=$BOOT"
printf LABPASSWORD | cryptsetup open --key-file=- "$LUKS" lab-luks
vgchange -ay --devices /dev/mapper/lab-luks qubes_dom0
lvs --devices /dev/mapper/lab-luks qubes_dom0
mkdir -p "$M"
mount /dev/qubes_dom0/root "$M"
mount "$BOOT" "$M/boot"
cat "$M/etc/selinux/config" 2>/dev/null | grep -E '^SELINUX=' || echo "no selinux config"
ls "$M/etc/ssh/" | grep host || echo "no host keys before"
ssh-keygen -A -f "$M"
ls -la "$M/etc/ssh/" | grep host
ls -la "$M/etc/systemd/system/" | grep -i initial || true
ln -sf /dev/null "$M/etc/systemd/system/initial-setup.service"
mkdir -p "$M/root/probe/rpms"
cp "$B/probe-initrd.cpio.gz" "$B/probe-test.sh" "$M/root/probe/"
chmod 755 "$M/root/probe/probe-test.sh"
cp "$B"/rpms/*.rpm "$M/root/probe/rpms/"
grep -E '^GRUB_CMDLINE_XEN_DEFAULT' "$M/etc/default/grub"
ls "$M/boot" | grep -E 'xen|vmlinuz'
systemctl --root="$M" is-enabled lab-virtio-sshd.service || true
sync
umount "$M/boot" "$M"
vgchange -an --devices /dev/mapper/lab-luks qubes_dom0
cryptsetup close lab-luks
qemu-nbd --disconnect $NBD
echo OFFLINE_FIX_DONE
