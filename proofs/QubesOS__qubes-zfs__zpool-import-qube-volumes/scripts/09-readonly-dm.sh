#!/bin/bash
echo "### 09-readonly-dm $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
rpm -q zfs libzfs7 lvm2 cryptsetup systemd-udev
LUKSDISK=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_LUKSDISK
zpool list -H -o name | grep -q '^zp$' || zpool import -N zp
echo "imported: $(zpool list -H -o name | paste -sd' ')"
flags() {
  local d; d=$(readlink -f "$1")
  echo "$1 ($d, ro=$(cat /sys/class/block/$(basename $d)/ro)): $(udevadm info --query=property --name=$d | grep -E '^(DM_UDEV_DISABLE_DISK_RULES_FLAG|DM_UDEV_DISABLE_OTHER_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|DISK_RO)=' | paste -sd' ')"
}
echo "=== LUKS disk opened read-write"
cryptsetup open --key-file /root/zfs-test/keys/ext.key $LUKSDISK extcrypt
udevadm settle
flags /dev/mapper/extcrypt
cryptsetup close extcrypt
udevadm settle
echo "=== the same LUKS disk opened read-only (cryptsetup open --readonly)"
cryptsetup open --readonly --key-file /root/zfs-test/keys/ext.key $LUKSDISK extro
udevadm settle
flags /dev/mapper/extro
echo "--- a coldplug-style add event, as at boot (udevadm trigger --action=add)"
udevadm trigger --action=add --settle /dev/mapper/extro
flags /dev/mapper/extro
echo "--- a change event (udevadm trigger --action=change)"
udevadm trigger --action=change --settle /dev/mapper/extro
flags /dev/mapper/extro
echo "# zpool import (offered pools)"
zpool import 2>&1 | grep -E 'pool:|extro|dm-' | head -8
cryptsetup close extro
udevadm settle
echo "=== reopen read-write for the later tests"
cryptsetup open --key-file /root/zfs-test/keys/ext.key $LUKSDISK extcrypt
udevadm settle
flags /dev/mapper/extcrypt
echo "READONLY_DM_DONE"
