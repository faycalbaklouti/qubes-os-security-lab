#!/bin/bash
set -euo pipefail
DEV=${1:?block device}
PV_IMG=${2:-}
MD_IMG=${3:-}
BTRFS_IMG=${4:-}

swapoff -a 2>/dev/null || true
umount -l "${DEV}"* 2>/dev/null || true

dd if=/dev/zero of="$DEV" bs=1M count=2 conv=fsync status=none
{
  echo "label: gpt"
  for i in $(seq 1 16); do
    start=$(( 2048 + (i - 1) * 16384 ))
    echo "start=${start}, size=16384, name=u49part${i}"
  done
} | sfdisk --force "$DEV" >/dev/null
partprobe "$DEV" 2>/dev/null || true
sleep 1

if [ -n "$PV_IMG" ] && [ -r "$PV_IMG" ]; then
  dd if="$PV_IMG" of="${DEV}1" bs=1M count=2 conv=fsync status=none
  dd if="$PV_IMG" of="${DEV}10" bs=1M count=2 conv=fsync status=none
fi
if [ -n "$MD_IMG" ] && [ -r "$MD_IMG" ]; then
  dd if="$MD_IMG" of="${DEV}2" bs=1M count=2 conv=fsync status=none
  dd if="$MD_IMG" of="${DEV}11" bs=1M count=2 conv=fsync status=none
fi
if [ -n "$BTRFS_IMG" ] && [ -r "$BTRFS_IMG" ]; then
  dd if="$BTRFS_IMG" of="${DEV}3" bs=1M count=4 conv=fsync status=none
  dd if="$BTRFS_IMG" of="${DEV}12" bs=1M count=4 conv=fsync status=none
fi
for i in 4 5 6 7 8 9 13 14 15 16; do
  mkfs.ext4 -q -F -L "u49p${i}" "${DEV}${i}" 2>/dev/null || true
done
sync
blockdev --flushbufs "$DEV" 2>/dev/null || true
sfdisk -l "$DEV" | head -25
