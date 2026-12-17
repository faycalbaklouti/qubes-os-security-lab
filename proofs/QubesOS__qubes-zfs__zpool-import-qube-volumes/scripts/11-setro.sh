#!/bin/bash
LABEL=${1:?label}
echo "### 11-setro $LABEL $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} built on %{BUILDHOST}\n' libzfs7
LUKSDISK=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_LUKSDISK
[ -e /dev/mapper/extcrypt ] || cryptsetup open --key-file /root/zfs-test/keys/ext.key $LUKSDISK extcrypt
udevadm settle
D=$(readlink -f /dev/mapper/extcrypt)
state() { echo "$1: $D ro=$(cat /sys/class/block/$(basename $D)/ro) $(udevadm info --query=property --name=$D | grep -E '^(DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|DISK_RO)=' | paste -sd' ')"; }
state "opened read-write"
echo "=== the open mapping made read-only afterwards: blockdev --setro"
blockdev --setro $D; udevadm settle
state "after blockdev --setro"
rm -f /run/blkid/blkid.tab
echo "lukspool offered: $(zpool import 2>/dev/null | grep -c 'pool: lukspool')"
udevadm trigger --action=change --settle $D
state "after a change event"
echo "lukspool offered: $(zpool import 2>/dev/null | grep -c 'pool: lukspool')"
blockdev --setrw $D; udevadm settle
state "after blockdev --setrw"
echo "SETRO_DONE $LABEL"
