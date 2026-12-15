#!/bin/bash
set -euo pipefail
echo "### 12c-import-and-prep-reboot $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

echo "=== Check /dev/disk/by-id and by-partuuid for sdb / luks ==="
ls -la /dev/disk/by-id/ /dev/disk/by-partuuid/ 2>&1 || true

echo "=== Re-import zp (with 44 zvols inside!) using zpool import -d /dev/disk/by-id zp ==="
zpool import -d /dev/disk/by-id zp
udevadm settle --timeout=30 || true
sleep 2

IMP_LEAKED=0
for d in /dev/zd*; do
  [ -b "$d" ] || continue
  val=$(udevadm info -q property -n "$d" | grep '^QUBES_IS_PART_OF_QVM_POOL=' || true)
  if [ "$val" != "QUBES_IS_PART_OF_QVM_POOL=1" ]; then
    ds=$(/usr/lib/udev/zvol_id "$d" 2>&1 || true)
    echo "IMPORT LEAKED (timeout=1000ms): $d ($ds) -> [$val]"
    IMP_LEAKED=$((IMP_LEAKED + 1))
  fi
done
echo "44-zvol import leaked count (default 1000ms): $IMP_LEAKED"
echo "qvm-block dom0:zd count after 44-zvol import: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd' || true)"

echo "=== Test ZPOOL_IMPORT_PATH=/dev/disk/by-id:/dev/disk/by-partuuid vs bare zpool import while 4 halted qubes hold payloads ==="
rm -f /run/blkid/blkid.tab
echo "--- bare zpool import ---"
zpool import 2>&1 || true
echo "blkid.tab zd lines after bare zpool import: $(grep -c 'zd[0-9]' /run/blkid/blkid.tab 2>/dev/null || echo 0)"
rm -f /run/blkid/blkid.tab
echo "--- ZPOOL_IMPORT_PATH=/dev/disk/by-id:/dev/disk/by-partuuid zpool import ---"
ZPOOL_IMPORT_PATH=/dev/disk/by-id:/dev/disk/by-partuuid zpool import 2>&1 || true
echo "blkid.tab exists after ZPOOL_IMPORT_PATH zpool import: $(ls /run/blkid/blkid.tab 2>&1 || true)"

echo "=== Clean up burst dataset and refresh /etc/zfs/zpool.cache ==="
zfs destroy -r zp/qubes/u49-impburst 2>/dev/null || true
udevadm settle --timeout=15 || true
zpool set cachefile=/etc/zfs/zpool.cache zp
ls -la /etc/zfs/zpool.cache
zpool list -o name,guid,size,health,cachefile
zfs list -r -t all -o name,type,volmode,org.qubes-os:part-of-qvm-pool zp
echo "READY_FOR_REBOOT_1"
