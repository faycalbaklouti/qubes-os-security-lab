#!/bin/bash
set -euo pipefail
echo "### 11-helper-failure-modes $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "WORKING: EXP-U49 - testing zvol_is_qubes_volume failure modes in both directions"

cleanup_zvol_id_bind() {
  if mountpoint -q /usr/lib/udev/zvol_id 2>/dev/null; then
    umount /usr/lib/udev/zvol_id 2>/dev/null || true
  fi
  echo 1000 > /sys/module/zfs/parameters/zvol_open_timeout_ms 2>/dev/null || true
}
trap cleanup_zvol_id_bind EXIT

echo "=================================================================="
echo "TEST 11A: Fail-OPEN Direction 1 — Qubes zvol (org.qubes-os:part-of-qvm-pool=true) with volmode=full and 15 GPT partitions (p1..p9 vs p10..p16)"
echo "=================================================================="
zfs destroy -r zp/qubes/u49-vf-test 2>/dev/null || true
zfs create -s -V 512M -o volmode=full zp/qubes/u49-vf-test
udevadm settle --timeout=15 || true
VFDEV=$(readlink -f /dev/zvol/zp/qubes/u49-vf-test)
echo "Created $VFDEV for zp/qubes/u49-vf-test"
zfs get -H volmode,org.qubes-os:part-of-qvm-pool zp/qubes/u49-vf-test

SINCE_11A=$(date '+%F %T')
{
  echo "label: gpt"
  for idx in $(seq 1 15); do
    echo "size=16384, name=u49part$idx"
  done
} | sfdisk --force "$VFDEV" >/dev/null
partprobe "$VFDEV" 2>&1 || true
udevadm settle --timeout=15 || true
sleep 1
dd if=/root/exp-u49/blobs/pv-qubes_dom0.img of="${VFDEV}p1" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/pv-qubes_dom0.img of="${VFDEV}p10" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/md-u25.img of="${VFDEV}p2" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/md-u25.img of="${VFDEV}p11" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/btrfs-dom0-uuid.img of="${VFDEV}p3" bs=1M count=4 conv=fsync status=none
dd if=/root/exp-u49/blobs/btrfs-dom0-uuid.img of="${VFDEV}p12" bs=1M count=4 conv=fsync status=none
for idx in 4 5 6 7 8 9 13 14 15; do
  mkfs.ext4 -q -F -L "u49p$idx" "${VFDEV}p$idx" >/dev/null 2>&1 || true
done
sync
udevadm trigger --action=add "$VFDEV" "${VFDEV}"p*
udevadm settle --timeout=15 || true
sleep 2

echo "--- Per-device helper output & udev properties for $VFDEV and its 16 partitions ---"
for d in "$VFDEV" "${VFDEV}"p{1..15}; do
  [ -b "$d" ] || continue
  zid_rc=0; zid=$(/usr/lib/udev/zvol_id "$d" 2>&1) || zid_rc=$?
  zqv_rc=0; zqv=$(/usr/lib/udev/zvol_is_qubes_volume "$d" 2>&1) || zqv_rc=$?
  props=$(udevadm info -q property -n "$d" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|ID_FS_TYPE|ID_FS_LABEL|ID_FS_UUID|ID_PART_ENTRY_NAME)=' | paste -sd' ')
  echo "$(basename "$d"): zvol_id=[$zid](rc=$zid_rc) helper=[$zqv](rc=$zqv_rc) | $props"
done

echo "--- dom0 side effects from 11A ---"
echo "qvm-block ls (dom0:zd*):"
qvm-block ls 2>&1 | grep 'dom0:zd' || echo "(none)"
echo "/dev/disk/by-label pointing to zd*:"
for l in /dev/disk/by-label/*; do [ -e "$l" ] || continue; t=$(readlink -f "$l"); case "$t" in /dev/zd*) echo "  $l -> $t";; esac; done
echo "/proc/mdstat:"
cat /proc/mdstat
echo "/sys/fs/btrfs:"
for f in /sys/fs/btrfs/*/devices/*; do [ -e "$f" ] && echo "  $f -> $(readlink -f "$f")"; done
echo "/run/lvm/pvs_online / vgs_online:"
ls -la /run/lvm/pvs_online /run/lvm/vgs_online 2>&1 || true
echo "journal since $SINCE_11A (md/btrfs/lvm/zed):"
journalctl --since="$SINCE_11A" --no-pager -o short-iso | grep -iE 'md|btrfs|lvm|pvscan|vgchange|zed|zd[0-9]' | grep -v -E 'audit:|AVC|exp-u49' | tail -n 30 || true

echo "--- cleanup 11A ---"
for md in /dev/md*; do
  [ -b "$md" ] && mdadm --stop "$md" 2>&1 || true
done
for f in /run/lvm/pvs_online/*; do
  [ -e "$f" ] || continue
  case "$(basename "$f")" in
    s6wpbX*) ;;
    *) echo "Found guest PV in /run/lvm/pvs_online: $f"; cat "$f" 2>&1 || true; rm -f "$f" ;;
  esac
done
zfs destroy -r zp/qubes/u49-vf-test
udevadm settle --timeout=10 || true
sleep 1

echo "=================================================================="
echo "TEST 11B: Fail-OPEN Direction 2 — whole-disk Qubes zvol (volmode=dev) when zvol_id returns non-zero (open timeout / lock contention / error)"
echo "=================================================================="
zfs destroy -r zp/qubes/u49-fo 2>/dev/null || true
zfs create zp/qubes/u49-fo
zfs create -s -V 16M zp/qubes/u49-fo/mdvol
zfs create -s -V 16M zp/qubes/u49-fo/lvmvol
zfs create -s -V 140M zp/qubes/u49-fo/btrfsvol
zfs create -s -V 140M zp/qubes/u49-fo/zfsvol
udevadm settle --timeout=15 || true
D_MD=$(readlink -f /dev/zvol/zp/qubes/u49-fo/mdvol)
D_LVM=$(readlink -f /dev/zvol/zp/qubes/u49-fo/lvmvol)
D_BTRFS=$(readlink -f /dev/zvol/zp/qubes/u49-fo/btrfsvol)
D_ZFS=$(readlink -f /dev/zvol/zp/qubes/u49-fo/zfsvol)

dd if=/root/exp-u49/blobs/md-u25.img of="$D_MD" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/pv-qubes_dom0.img of="$D_LVM" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/btrfs-real-dom0-uuid.img of="$D_BTRFS" bs=1M count=128 conv=fsync status=none
dd if=/root/exp-u49/blobs/zpool-other.img of="$D_ZFS" bs=1M count=128 conv=fsync status=none
sync

echo "--- 11B-0: Baseline with working zvol_id (udevadm trigger --action=add) ---"
udevadm trigger --action=add "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"
udevadm settle --timeout=15 || true
for d in "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"; do
  props=$(udevadm info -q property -n "$d" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|ID_FS_TYPE|ID_FS_UUID)=' | paste -sd' ')
  echo "BASELINE $(basename "$d"): $props"
done
echo "BASELINE qvm-block dom0:zd count: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd' || true)"

echo "--- 11B-1: Deterministic test of zvol_id non-zero exit (simulating zvol_open -ERESTARTSYS/-ENXIO/-EBUSY timeout) ---"
SINCE_11B=$(date '+%F %T')
mount --bind /bin/false /usr/lib/udev/zvol_id
echo "Direct helper check while zvol_id exits 1:"
for d in "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"; do
  rc=0; out=$(/usr/lib/udev/zvol_is_qubes_volume "$d" 2>&1) || rc=$?
  echo "  zvol_is_qubes_volume $d -> stdout=[$out] rc=$rc"
done
udevadm trigger --action=add "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"
udevadm settle --timeout=15 || true
umount /usr/lib/udev/zvol_id
sleep 2

echo "--- udev properties AFTER zvol_id returned non-zero on action=add ---"
for d in "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"; do
  props=$(udevadm info -q property -n "$d" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|ID_FS_TYPE|ID_FS_UUID|ID_FS_LABEL)=' | paste -sd' ')
  echo "FAILOPEN $(basename "$d"): $props"
done
echo "--- dom0 side effects AFTER zvol_id returned non-zero ---"
echo "qvm-block ls (dom0:zd*):"
qvm-block ls 2>&1 | grep 'dom0:zd' || echo "(none)"
echo "/proc/mdstat:"
cat /proc/mdstat
echo "/sys/fs/btrfs:"
for f in /sys/fs/btrfs/*/devices/*; do [ -e "$f" ] && echo "  $f -> $(readlink -f "$f")"; done
echo "/dev/disk/by-id & by-uuid pointing to zd*:"
for l in /dev/disk/*/*; do [ -e "$l" ] || continue; t=$(readlink -f "$l"); case "$t" in /dev/zd*) echo "  $l -> $t";; esac; done
echo "/run/lvm/pvs_online / vgs_online:"
ls -la /run/lvm/pvs_online /run/lvm/vgs_online 2>&1 || true
echo "journal since $SINCE_11B (md/btrfs/lvm/zed/qubes-block):"
journalctl --since="$SINCE_11B" --no-pager -o short-iso | grep -iE 'md|btrfs|lvm|pvscan|vgchange|zed|zd[0-9]|qubes-block' | grep -v -E 'audit:|AVC|exp-u49' | tail -n 35 || true

echo "--- cleanup 11B ---"
for md in /dev/md*; do
  [ -b "$md" ] && mdadm --stop "$md" 2>&1 || true
done
for f in /run/lvm/pvs_online/*; do
  [ -e "$f" ] || continue
  case "$(basename "$f")" in
    s6wpbX*) ;;
    *) echo "Found guest PV in /run/lvm/pvs_online: $f"; cat "$f" 2>&1 || true; rm -f "$f" ;;
  esac
done
zfs destroy -r zp/qubes/u49-fo
udevadm settle --timeout=10 || true
sleep 1

echo "=================================================================="
echo "TEST 11C: Fail-OPEN on real spa_namespace_lock / zvol creation burst (reproducing #10013 mechanism without mocking)"
echo "=================================================================="
zfs destroy -r zp/qubes/u49-burst 2>/dev/null || true
zfs create zp/qubes/u49-burst
echo 1 > /sys/module/zfs/parameters/zvol_open_timeout_ms
for idx in $(seq 1 24); do
  zfs create -s -V 4M "zp/qubes/u49-burst/v$idx" &
done
wait
udevadm settle --timeout=20 || true
echo 1000 > /sys/module/zfs/parameters/zvol_open_timeout_ms
sleep 1
BURST_LEAKED=0
for d in /dev/zd*; do
  [ -b "$d" ] || continue
  ds=$(/usr/lib/udev/zvol_id "$d" 2>/dev/null || true)
  case "$ds" in
    zp/qubes/u49-burst/*)
      val=$(udevadm info -q property -n "$d" | grep '^QUBES_IS_PART_OF_QVM_POOL=' || true)
      if [ "$val" != "QUBES_IS_PART_OF_QVM_POOL=1" ]; then
        echo "NATURAL FAIL-OPEN: $d ($ds) -> $val"
        BURST_LEAKED=$((BURST_LEAKED + 1))
      fi
      ;;
  esac
done
echo "Burst leaked count (zvol_open_timeout_ms=1): $BURST_LEAKED"
echo "qvm-block ls dom0:zd after burst:"
qvm-block ls 2>&1 | grep 'dom0:zd' | head -n 20 || true
zfs destroy -r zp/qubes/u49-burst
udevadm settle --timeout=10 || true

echo "=================================================================="
echo "TEST 11D: Opposite Direction (Fail-CLOSED false positive) — Non-Qubes dom0-owned zvols wrongly ignored by dom0"
echo "=================================================================="
zfs destroy -r zp/dom0-parttest 2>/dev/null || true
zfs destroy -r "zp/dom0 space" 2>/dev/null || true

echo "--- 11D-1: Non-Qubes dom0 zvol zp/dom0-parttest (volmode=full) with 15 GPT ext4 partitions ---"
zfs create -s -V 512M -o volmode=full zp/dom0-parttest
udevadm settle --timeout=15 || true
DPDEV=$(readlink -f /dev/zvol/zp/dom0-parttest)
zfs get -H volmode,org.qubes-os:part-of-qvm-pool zp/dom0-parttest
{
  echo "label: gpt"
  for idx in $(seq 1 15); do
    echo "size=16384, name=dom0p$idx"
  done
} | sfdisk --force "$DPDEV" >/dev/null
partprobe "$DPDEV" 2>&1 || true
udevadm settle --timeout=15 || true
for idx in $(seq 1 15); do
  mkfs.ext4 -q -F -L "dom0p$idx" "${DPDEV}p$idx" >/dev/null 2>&1
done
udevadm trigger --action=change "${DPDEV}"p*
udevadm settle --timeout=15 || true
sleep 1
for idx in 1 8 9 10 11 15; do
  d="${DPDEV}p$idx"
  zid_rc=0; zid=$(/usr/lib/udev/zvol_id "$d" 2>&1) || zid_rc=$?
  zqv_rc=0; zqv=$(/usr/lib/udev/zvol_is_qubes_volume "$d" 2>&1) || zqv_rc=$?
  props=$(udevadm info -q property -n "$d" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|ID_FS_TYPE|ID_FS_LABEL)=' | paste -sd' ')
  echo "$(basename "$d"): zvol_id=[$zid](rc=$zid_rc) helper=[$zqv](rc=$zqv_rc) | $props"
done
echo "/dev/disk/by-label/dom0p* symlinks created:"
ls -la /dev/disk/by-label/dom0p* 2>&1 || true

echo "--- 11D-2: Non-Qubes dom0 zvol with a space in dataset name: 'zp/dom0 space' ---"
zfs create -s -V 32M -o volmode=full "zp/dom0 space"
udevadm settle --timeout=15 || true
SPDEV=$(readlink -f "/dev/zvol/zp/dom0+space")
mkfs.ext4 -q -F -L "dom0space" "$SPDEV" >/dev/null 2>&1
udevadm trigger --action=change "$SPDEV"
udevadm settle --timeout=15 || true
sleep 1
zid_rc=0; zid=$(/usr/lib/udev/zvol_id "$SPDEV" 2>&1) || zid_rc=$?
zqv_rc=0; zqv=$(/usr/lib/udev/zvol_is_qubes_volume "$SPDEV" 2>&1) || zqv_rc=$?
props=$(udevadm info -q property -n "$SPDEV" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|ID_FS_TYPE|ID_FS_LABEL)=' | paste -sd' ')
echo "$(basename "$SPDEV") ('zp/dom0 space'): zvol_id=[$zid](rc=$zid_rc) helper=[$zqv](rc=$zqv_rc) | $props"
ls -la /dev/disk/by-label/dom0space 2>&1 || true

echo "--- cleanup 11D ---"
zfs destroy -r zp/dom0-parttest
zfs destroy -r "zp/dom0 space"
udevadm settle --timeout=10 || true

echo "--- check qubes.app.remove_pool definition ---"
python3 -c 'import inspect, qubes.app; print(inspect.getsource(qubes.app.QubesBase.remove_pool))' 2>&1 || true
echo "DONE 11-helper-failure-modes"
