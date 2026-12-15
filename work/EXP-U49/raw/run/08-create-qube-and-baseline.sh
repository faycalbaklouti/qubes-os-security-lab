#!/bin/bash
set -euo pipefail
echo "### 08-create-qube-and-baseline $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

echo "=== check existing btrfs blob and create real mounted dom0 btrfs loop with matching UUID ==="
blkid /root/exp-u49/blobs/* 2>&1 || true

# Check if btrfs tools are installed in dom0
which mkfs.btrfs btrfstune 2>&1 || true
if [ ! -f /root/exp-u49/blobs/dom0-btrfs-host.img ]; then
  if command -v mkfs.btrfs >/dev/null 2>&1; then
    truncate -s 128M /root/exp-u49/blobs/dom0-btrfs-host.img
    mkfs.btrfs -q -L u49dom0btrfs /root/exp-u49/blobs/dom0-btrfs-host.img
    DOM0_BTRFS_UUID=$(blkid -s UUID -o value /root/exp-u49/blobs/dom0-btrfs-host.img)
    echo "Created dom0 btrfs host loop UUID=$DOM0_BTRFS_UUID"
    mkdir -p /mnt/u49-dom0-btrfs
    mount -o loop /root/exp-u49/blobs/dom0-btrfs-host.img /mnt/u49-dom0-btrfs
    echo "DOM0_REAL_BTRFS_MARKER" > /mnt/u49-dom0-btrfs/marker.txt
    # Create guest btrfs image with SAME UUID
    truncate -s 128M /root/exp-u49/blobs/btrfs-real-dom0-uuid.img
    mkfs.btrfs -q -L u49guestbtrfs -U "$DOM0_BTRFS_UUID" /root/exp-u49/blobs/btrfs-real-dom0-uuid.img
    mkdir -p /tmp/u49-gbtrfs-mnt
    mount -o loop /root/exp-u49/blobs/btrfs-real-dom0-uuid.img /tmp/u49-gbtrfs-mnt 2>&1 || true
    if mountpoint -q /tmp/u49-gbtrfs-mnt; then
      echo "GUEST_BTRFS_MARKER" > /tmp/u49-gbtrfs-mnt/marker.txt
      umount /tmp/u49-gbtrfs-mnt
    fi
    rmdir /tmp/u49-gbtrfs-mnt 2>/dev/null || true
    blkid /root/exp-u49/blobs/dom0-btrfs-host.img /root/exp-u49/blobs/btrfs-real-dom0-uuid.img
  else
    echo "mkfs.btrfs absent in dom0; keeping pre-built btrfs-dom0-uuid.img"
  fi
fi

echo "=== check initramfs udev rules ==="
lsinitrd "/boot/initramfs-$(uname -r).img" 2>/dev/null | grep -iE 'qubes|zfs|zvol|lvm|90qubes' || true

echo "=== create throwaway AppVM u49-att on zfs-pool ==="
if qvm-check u49-att >/dev/null 2>&1; then
  qvm-kill u49-att 2>/dev/null || true
  qvm-remove -f u49-att 2>/dev/null || true
fi
qvm-create -P zfs-pool --template fedora-44-xfce --label red u49-att
qvm-prefs u49-att netvm ''
qvm-prefs u49-att memory 512
qvm-prefs u49-att maxmem 1024
qvm-volume ls u49-att
zfs list -t all -o name,type,volsize,volmode,snapdev,org.qubes-os:part-of-qvm-pool zp

echo "=== observe BEFORE start ==="
TAG=t08-before-start bash /root/exp-u49/bin/obs.sh

echo "=== arm audit and start u49-att ==="
bash /root/exp-u49/bin/audit.sh t08 arm
qvm-start u49-att
sleep 3
TAG=t08-after-start bash /root/exp-u49/bin/obs.sh
bash /root/exp-u49/bin/audit.sh t08 report

echo "=== inspect block devices inside u49-att ==="
qvm-run -p -u root u49-att 'lsblk -o NAME,SIZE,TYPE,FSTYPE,MOUNTPOINT; swapon -s; df -h'

echo "=== stage payload blobs inside u49-att:/tmp/u49-blobs ==="
qvm-run -p -u root u49-att 'mkdir -p /tmp/u49-blobs'
for f in pv-qubes_dom0.img pv-u25-guestvg.img md-u25.img btrfs-dom0-uuid.img zpool-other.img zpool-same-diffguid.img zpool-same-guid.img; do
  if [ -r "/root/exp-u49/blobs/$f" ]; then
    qvm-run -p -u root u49-att "cat > /tmp/u49-blobs/$f" < "/root/exp-u49/blobs/$f"
  fi
done
if [ -r "/root/exp-u49/blobs/btrfs-real-dom0-uuid.img" ]; then
  qvm-run -p -u root u49-att "cat > /tmp/u49-blobs/btrfs-real-dom0-uuid.img" < "/root/exp-u49/blobs/btrfs-real-dom0-uuid.img"
fi
qvm-run -p -u root u49-att 'ls -lh /tmp/u49-blobs/'
