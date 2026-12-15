#!/bin/bash
# EXP-U32 dom0 helper: start recording before a card is inserted.  Usage: u32-arm.sh <tag>
set -u
TAG=${1:?tag}
D=/root/completion-20261212/EXP-U32/$TAG
mkdir -p "$D"
date -u +%FT%T.%NZ > "$D/armed-at"
date '+%Y-%m-%d %H:%M:%S' > "$D/armed-at-local"
auditctl -D -k u32exec >/dev/null 2>&1
auditctl -D -k u32dev >/dev/null 2>&1
for b in /usr/sbin/lvm /usr/sbin/blkid /usr/sbin/mdadm /usr/sbin/mdmon /usr/sbin/btrfs /usr/sbin/cryptsetup \
         /usr/bin/udisksctl /usr/bin/mount /usr/sbin/e2fsck /usr/sbin/fsck /usr/sbin/fsck.vfat /usr/sbin/fsck.exfat \
         /usr/sbin/dmsetup /usr/sbin/sfdisk /usr/sbin/partx /usr/sbin/kpartx /usr/lib/qubes/udev-block-add-change \
         /usr/bin/systemd-cryptsetup /usr/lib/systemd/systemd-cryptsetup; do
  [ -e "$b" ] && auditctl -w "$b" -p x -k u32exec 2>/dev/null
done
for n in mmcblk0 mmcblk0p1 mmcblk0p2 mmcblk0p3 mmcblk0p4 mmcblk0p5 md127 md126; do
  auditctl -w "/dev/$n" -p rw -k u32dev 2>/dev/null
done
auditctl -l | grep -c 'u32' | sed 's/^/audit rules armed: /'
systemctl stop u32-udevmon.service 2>/dev/null
systemctl reset-failed u32-udevmon.service 2>/dev/null
systemd-run --quiet --unit=u32-udevmon --property=StandardOutput="file:$D/udev-monitor.txt" \
  udevadm monitor --udev --kernel --property --subsystem-match=block
sleep 1
echo "armed $TAG at $(cat "$D/armed-at") boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname) udevmon=$(systemctl is-active u32-udevmon.service)"
