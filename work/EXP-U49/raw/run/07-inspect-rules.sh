#!/bin/bash
set -u
echo "### 07-inspect-rules $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "=== udev rules ==="
for f in /usr/lib/udev/rules.d/11-qubes-ignore-zvol-devices.rules /usr/lib/udev/rules.d/60-zvol.rules /usr/lib/udev/rules.d/69-vdev.rules /usr/lib/udev/rules.d/90-zfs.rules /usr/lib/udev/rules.d/99-qubes-block.rules /usr/lib/udev/rules.d/99z-qubes-mark-ready.rules; do
  echo "--- $f ---"
  cat "$f" 2>&1
done
echo "=== 69-dm-lvm / 64-btrfs / 64-md / 60-persistent-storage ==="
for f in /usr/lib/udev/rules.d/69-dm-lvm.rules /usr/lib/udev/rules.d/64-btrfs.rules /usr/lib/udev/rules.d/64-md-raid-assembly.rules /usr/lib/udev/rules.d/60-persistent-storage.rules; do
  echo "--- $f ---"
  grep -nE 'DM_UDEV_DISABLE|UDEV_DISABLE_PERSISTENT|ID_FS_|blkid|lvm|mdadm|btrfs|GOTO|LABEL|ENV{' "$f" 2>&1 | head -n 45
done
echo "=== 90qubes-udev dracut ==="
cat /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh 2>&1
echo "=== /etc/zfs/zed.d ==="
ls -la /etc/zfs/zed.d/ 2>&1
echo "=== zfs systemd units ==="
for u in zfs-import-cache.service zfs-import-scan.service zfs-mount.service zfs-zed.service zfs-volume-wait.service; do
  echo "--- $u ---"
  cat "/usr/lib/systemd/system/$u" 2>&1
done
echo "=== lvm.conf and system.devices ==="
ls -la /etc/lvm/devices/system.devices 2>&1
cat /etc/lvm/devices/system.devices 2>&1
lvmconfig devices/use_devicesfile devices/scan_lvs devices/global_filter devices/filter devices/obtain_device_list_from_udev 2>&1
