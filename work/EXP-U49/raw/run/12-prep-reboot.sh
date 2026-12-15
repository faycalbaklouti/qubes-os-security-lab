#!/bin/bash
set -euo pipefail
echo "### 12-prep-reboot $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "WORKING: EXP-U49 - staging halted qube zvol payloads for reboot test and checking export/import burst"

plant_in_qube() {
  local vm=$1 blob=$2 count_mb=$3
  if qvm-check "$vm" >/dev/null 2>&1; then
    qvm-kill "$vm" 2>/dev/null || true
    qvm-remove -f "$vm" 2>/dev/null || true
  fi
  qvm-create -P zfs-pool --template fedora-44-xfce --label orange "$vm"
  qvm-prefs "$vm" netvm ''
  qvm-prefs "$vm" memory 512
  qvm-prefs "$vm" maxmem 1024
  qvm-start "$vm"
  qvm-run -p -u root "$vm" 'set -e; systemctl stop qubes-mount-dirs.service 2>/dev/null || true; for m in /home /usr/local /rw/config /rw/usrlocal /rw; do umount -l "$m" 2>/dev/null || true; done; dd if=/dev/zero of=/dev/xvdb bs=1M count=8 conv=fsync status=none' </dev/null
  qvm-run -p -u root "$vm" "cat > /tmp/payload.img && dd if=/tmp/payload.img of=/dev/xvdb bs=1M count=$count_mb conv=fsync status=none && sync" < "$blob"
  qvm-shutdown --wait --timeout 90 "$vm"
}

plant_in_qube u49-lvm /root/exp-u49/blobs/pv-qubes_dom0.img 2
plant_in_qube u49-md /root/exp-u49/blobs/md-u25.img 2
plant_in_qube u49-btrfs /root/exp-u49/blobs/btrfs-real-dom0-uuid.img 128

echo "=== Verify staged zvols before reboot ==="
zfs list -r -t all -o name,type,volmode,org.qubes-os:part-of-qvm-pool zp
ls -la /etc/zfs/zpool.cache
zpool get -H cachefile zp
echo "=== Check zpool import with 4 halted qube zvols before reboot ==="
zpool import 2>&1 || true

echo "=== Test zpool export/import burst with 40 extra Qubes zvols (default zvol_open_timeout_ms=1000) ==="
zfs destroy -r zp/qubes/u49-impburst 2>/dev/null || true
zfs create zp/qubes/u49-impburst
for idx in $(seq 1 40); do
  zfs create -s -V 4M "zp/qubes/u49-impburst/v$idx"
done
udevadm settle --timeout=20 || true
zpool export zp
sleep 1
zpool import -c /etc/zfs/zpool.cache zp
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
echo "40-zvol import leaked count (default 1000ms): $IMP_LEAKED"
echo "qvm-block dom0:zd count after 40-zvol import: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd' || true)"
zfs destroy -r zp/qubes/u49-impburst
udevadm settle --timeout=15 || true

echo "=== Ensure zpool.cache is fresh before Reboot #1 ==="
zpool set cachefile=/etc/zfs/zpool.cache zp
ls -la /etc/zfs/zpool.cache
echo "READY_FOR_REBOOT_1"
