#!/bin/bash
set -euo pipefail
TAG_NAME=${1:-post-reboot-1}
echo "### 12b-$TAG_NAME $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "=== ZFS systemd unit status after boot ==="
for u in zfs-import-cache.service zfs-import-scan.service zfs-mount.service zfs-zed.service zfs-volume-wait.service; do
  echo "--- $u ---"
  systemctl status --no-pager "$u" 2>&1 | head -n 12 || true
done
echo "=== Stop sys-firewall/sys-net if autostarted ==="
qvm-shutdown --wait --timeout 60 sys-firewall sys-net sys-usb 2>/dev/null || true
sleep 2
TAG="$TAG_NAME" bash /root/exp-u49/bin/obs.sh
echo "=== Check zpool import right after boot ==="
zpool import 2>&1 || true
echo "=== Check /run/blkid/blkid.tab after zpool import ==="
grep -E 'zd[0-9]' /run/blkid/blkid.tab 2>&1 || echo "(no zd in blkid.tab)"
echo "=== Boot journal for zfs/zpool/zed/mdadm/btrfs/lvm/zvol ==="
journalctl -b --no-pager -o short-iso | grep -iE 'zfs|zpool|zed[|zvol|mdadm|btrfs|lvm|pvscan|zd[0-9]' | grep -v -E 'audit:|AVC' | tail -n 50 || true
