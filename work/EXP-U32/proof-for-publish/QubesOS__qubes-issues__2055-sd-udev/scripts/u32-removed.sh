#!/bin/bash
# EXP-U32 dom0 helper: record dom0's state after the card was removed, stop md arrays it left.  Usage: u32-removed.sh <tag>
set -u
TAG=${1:?tag}
D=/root/completion-20261212/EXP-U32/$TAG
{
echo "### after removal $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
journalctl -k --since "-120s" --no-pager -o short-monotonic | grep -v -E 'audit[:(]|kauditd' | grep -E 'mmc|card|EXT4|BTRFS|exFAT|FAT-fs|md[0-9]|md/|dm-|LVM' | tail -20
lsblk -o NAME,SIZE,TYPE,MOUNTPOINTS | grep -E 'mmc|md' || echo "(no card devices left)"
dmsetup ls | grep -v -E '^(qubes_dom0-|luks-40b2c296)' || echo "(no extra dm devices)"
grep -E '^md' /proc/mdstat || echo "(no md arrays)"
findmnt -rn | grep -E 'mmcblk|/run/media|/media|/dev/md' || echo "(no card mounts)"
swapon --show
ls -l /dev/disk/by-uuid | grep -E '31984903|6bdbdbac|25449812|40b2c296'
systemctl show -p What,ActiveState boot.mount | paste -sd' '
for m in $(awk '/^md[0-9]+ :/ {print $1}' /proc/mdstat); do
  echo "stopping leftover /dev/$m (dom0 itself uses no md arrays)"
  mdadm --stop "/dev/$m" 2>&1
done
} > "$D/after-removal.txt" 2>&1
cat "$D/after-removal.txt"
