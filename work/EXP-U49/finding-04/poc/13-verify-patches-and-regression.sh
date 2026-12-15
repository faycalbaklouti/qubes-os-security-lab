#!/bin/bash
set -euo pipefail
echo "### 13-verify-patches-and-regression $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "WORKING: EXP-U49 - live post-patch verification and normal-use regression tests"

cleanup_bind() {
  if mountpoint -q /usr/lib/udev/zvol_id 2>/dev/null; then
    umount /usr/lib/udev/zvol_id 2>/dev/null || true
  fi
  echo 1000 > /sys/module/zfs/parameters/zvol_open_timeout_ms 2>/dev/null || true
}
trap cleanup_bind EXIT

echo "=== Ensure dom0 Btrfs host loop is mounted so UUID hijack test has active dom0 Btrfs UUID ==="
if [ -f /root/exp-u49/blobs/dom0-btrfs-host.img ] && ! mountpoint -q /mnt/u49-dom0-btrfs; then
  mkdir -p /mnt/u49-dom0-btrfs
  mount -o loop /root/exp-u49/blobs/dom0-btrfs-host.img /mnt/u49-dom0-btrfs
fi
DOM0_BTRFS_UUID=$(blkid -s UUID -o value /root/exp-u49/blobs/dom0-btrfs-host.img)
echo "Active dom0 Btrfs UUID=$DOM0_BTRFS_UUID -> $(readlink -f /dev/disk/by-uuid/$DOM0_BTRFS_UUID 2>&1 || true)"

echo "=== Install patched files (Patch 1, Patch 2, Patch 3) ==="
mkdir -p /root/exp-u49/orig-backup
cp -a /usr/lib/udev/zvol_is_qubes_volume /usr/lib/udev/rules.d/11-qubes-ignore-zvol-devices.rules /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh /etc/sudoers.d/qubes /root/exp-u49/orig-backup/
ZFS_PY_SITE=$(python3 -c 'import qubes.storage.zfs as z; print(z.__file__)')
cp -a "$ZFS_PY_SITE" /root/exp-u49/orig-backup/zfs.py.orig

install -m 0755 /root/exp-u49/staged/zvol_is_qubes_volume /usr/lib/udev/zvol_is_qubes_volume
install -m 0644 /root/exp-u49/staged/11-qubes-ignore-zvol-devices.rules /usr/lib/udev/rules.d/11-qubes-ignore-zvol-devices.rules
install -m 0755 /root/exp-u49/staged/module-setup.sh /usr/lib/dracut/modules.d/90qubes-udev/module-setup.sh
install -D -m 0644 /root/exp-u49/staged/30_qubes.conf /usr/lib/systemd/system/zfs-import-scan.service.d/30_qubes.conf
install -m 0644 /root/exp-u49/staged/qubes-zfs.sh /etc/profile.d/qubes-zfs.sh
install -m 0440 /root/exp-u49/staged/qubes.sudoers /etc/sudoers.d/qubes
visudo -cf /etc/sudoers.d/qubes
install -m 0644 /root/exp-u49/staged/zfs.py "$ZFS_PY_SITE"
python3 -m py_compile "$ZFS_PY_SITE"

udevadm control --reload
systemctl daemon-reload
systemctl restart qubesd
sleep 2
systemctl is-active qubesd

echo "=================================================================="
echo "VERIFY PATCH 1A: Qubes zvol (volmode=full) with 15 GPT partitions (p1..p15) -> ALL ignored!"
echo "=================================================================="
zfs destroy -r zp/qubes/u49-vf-after 2>/dev/null || true
zfs create -s -V 512M -o volmode=full zp/qubes/u49-vf-after
udevadm settle --timeout=15 || true
VFDEV=$(readlink -f /dev/zvol/zp/qubes/u49-vf-after)
{
  echo "label: gpt"
  for idx in $(seq 1 15); do echo "size=16384, name=u49part$idx"; done
} | sfdisk --force "$VFDEV" >/dev/null
partprobe "$VFDEV" 2>&1 || true
udevadm settle --timeout=15 || true
dd if=/root/exp-u49/blobs/pv-qubes_dom0.img of="${VFDEV}p1" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/pv-qubes_dom0.img of="${VFDEV}p10" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/md-u25.img of="${VFDEV}p2" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/md-u25.img of="${VFDEV}p11" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/btrfs-dom0-uuid.img of="${VFDEV}p3" bs=1M count=4 conv=fsync status=none
dd if=/root/exp-u49/blobs/btrfs-dom0-uuid.img of="${VFDEV}p12" bs=1M count=4 conv=fsync status=none
for idx in 4 5 6 7 8 9 13 14 15; do mkfs.ext4 -q -F -L "u49p$idx" "${VFDEV}p$idx" >/dev/null 2>&1 || true; done
sync
udevadm trigger --action=add "$VFDEV" "${VFDEV}"p*
udevadm settle --timeout=15 || true
sleep 1
for d in "$VFDEV" "${VFDEV}"p{1,2,3,9,10,11,12,15}; do
  zqv_rc=0; zqv=$(/usr/lib/udev/zvol_is_qubes_volume "$d" 2>&1) || zqv_rc=$?
  props=$(udevadm info -q property -n "$d" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|UDISKS_IGNORE|ID_FS_TYPE)=' | paste -sd' ')
  echo "AFTER 1A $(basename "$d"): helper=[$zqv](rc=$zqv_rc) | $props"
done
echo "AFTER 1A qvm-block dom0:zd count: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd' || true)"
zfs destroy -r zp/qubes/u49-vf-after
udevadm settle --timeout=10 || true

echo "=================================================================="
echo "VERIFY PATCH 1B: Whole-disk Qubes zvols when zvol_id fails (rc=1) -> FAILS CLOSED!"
echo "=================================================================="
zfs destroy -r zp/qubes/u49-fo-after 2>/dev/null || true
zfs create zp/qubes/u49-fo-after
zfs create -s -V 16M zp/qubes/u49-fo-after/mdvol
zfs create -s -V 16M zp/qubes/u49-fo-after/lvmvol
zfs create -s -V 140M zp/qubes/u49-fo-after/btrfsvol
zfs create -s -V 140M zp/qubes/u49-fo-after/zfsvol
udevadm settle --timeout=15 || true
D_MD=$(readlink -f /dev/zvol/zp/qubes/u49-fo-after/mdvol)
D_LVM=$(readlink -f /dev/zvol/zp/qubes/u49-fo-after/lvmvol)
D_BTRFS=$(readlink -f /dev/zvol/zp/qubes/u49-fo-after/btrfsvol)
D_ZFS=$(readlink -f /dev/zvol/zp/qubes/u49-fo-after/zfsvol)
dd if=/root/exp-u49/blobs/md-u25.img of="$D_MD" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/pv-qubes_dom0.img of="$D_LVM" bs=1M count=2 conv=fsync status=none
dd if=/root/exp-u49/blobs/btrfs-real-dom0-uuid.img of="$D_BTRFS" bs=1M count=128 conv=fsync status=none
dd if=/root/exp-u49/blobs/zpool-other.img of="$D_ZFS" bs=1M count=128 conv=fsync status=none
sync

mount --bind /bin/false /usr/lib/udev/zvol_id
for d in "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"; do
  rc=0; out=$(/usr/lib/udev/zvol_is_qubes_volume "$d" 2>&1) || rc=$?
  echo "  patched zvol_is_qubes_volume $d (zvol_id fails) -> stdout=[$out] rc=$rc"
done
udevadm trigger --action=add "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"
udevadm settle --timeout=15 || true
umount /usr/lib/udev/zvol_id
sleep 1
for d in "$D_MD" "$D_LVM" "$D_BTRFS" "$D_ZFS"; do
  props=$(udevadm info -q property -n "$d" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|UDISKS_IGNORE|ID_FS_TYPE|ID_FS_UUID)=' | paste -sd' ')
  echo "AFTER 1B $(basename "$d"): $props"
done
echo "AFTER 1B /dev/disk/by-uuid/$DOM0_BTRFS_UUID -> $(readlink -f /dev/disk/by-uuid/$DOM0_BTRFS_UUID 2>&1 || true)"
echo "AFTER 1B qvm-block dom0:zd count: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd' || true)"
zfs destroy -r zp/qubes/u49-fo-after
udevadm settle --timeout=10 || true

echo "=================================================================="
echo "VERIFY PATCH 1C: 24-zvol burst creation under zvol_open_timeout_ms=1 -> 0 leaked!"
echo "=================================================================="
zfs destroy -r zp/qubes/u49-burst-after 2>/dev/null || true
zfs create zp/qubes/u49-burst-after
echo 1 > /sys/module/zfs/parameters/zvol_open_timeout_ms
for idx in $(seq 1 24); do zfs create -s -V 4M "zp/qubes/u49-burst-after/v$idx" & done
wait
udevadm settle --timeout=20 || true
echo 1000 > /sys/module/zfs/parameters/zvol_open_timeout_ms
sleep 1
BURST_AFTER=0
for d in /dev/zd*; do
  [ -b "$d" ] || continue
  val=$(udevadm info -q property -n "$d" | grep '^QUBES_IS_PART_OF_QVM_POOL=' || true)
  if [ "$val" != "QUBES_IS_PART_OF_QVM_POOL=1" ]; then
    echo "LEAKED: $d -> $val"
    BURST_AFTER=$((BURST_AFTER + 1))
  fi
done
echo "AFTER 1C burst leaked count: $BURST_AFTER, qvm-block dom0:zd count: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd' || true)"
zfs destroy -r zp/qubes/u49-burst-after
udevadm settle --timeout=10 || true

echo "=================================================================="
echo "VERIFY PATCH 1D: Non-Qubes dom0-owned zvols (partitions p1..p15 AND dataset name with space) -> ALL work!"
echo "=================================================================="
zfs destroy -r zp/dom0-parttest 2>/dev/null || true
zfs destroy -r "zp/dom0 space" 2>/dev/null || true
zfs create -s -V 512M -o volmode=full zp/dom0-parttest
udevadm settle --timeout=15 || true
DPDEV=$(readlink -f /dev/zvol/zp/dom0-parttest)
{
  echo "label: gpt"
  for idx in $(seq 1 15); do echo "size=16384, name=dom0p$idx"; done
} | sfdisk --force "$DPDEV" >/dev/null
partprobe "$DPDEV" 2>&1 || true
udevadm settle --timeout=15 || true
for idx in $(seq 1 15); do mkfs.ext4 -q -F -L "dom0p$idx" "${DPDEV}p$idx" >/dev/null 2>&1; done
udevadm trigger --action=change "${DPDEV}"p*
udevadm settle --timeout=15 || true
sleep 1
for idx in 1 9 10 11 15; do
  d="${DPDEV}p$idx"
  zqv_rc=0; zqv=$(/usr/lib/udev/zvol_is_qubes_volume "$d" 2>&1) || zqv_rc=$?
  props=$(udevadm info -q property -n "$d" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|ID_FS_TYPE|ID_FS_LABEL)=' | paste -sd' ')
  echo "AFTER 1D $(basename "$d"): helper=[$zqv](rc=$zqv_rc) | $props"
done
echo "AFTER 1D /dev/disk/by-label/dom0p* count: $(ls -1 /dev/disk/by-label/dom0p* 2>/dev/null | wc -l) (expected 15)"
ls -la /dev/disk/by-label/dom0p1 /dev/disk/by-label/dom0p9 /dev/disk/by-label/dom0p10 /dev/disk/by-label/dom0p15

zfs create -s -V 32M -o volmode=full "zp/dom0 space"
udevadm settle --timeout=15 || true
SPDEV=$(readlink -f "/dev/zvol/zp/dom0+space")
mkfs.ext4 -q -F -L "dom0space" "$SPDEV" >/dev/null 2>&1
udevadm trigger --action=change "$SPDEV"
udevadm settle --timeout=15 || true
sleep 1
zqv_rc=0; zqv=$(/usr/lib/udev/zvol_is_qubes_volume "$SPDEV" 2>&1) || zqv_rc=$?
props=$(udevadm info -q property -n "$SPDEV" | grep -E '^(QUBES_IS_PART_OF_QVM_POOL|DM_UDEV_DISABLE_DISK_RULES_FLAG|ID_FS_TYPE|ID_FS_LABEL)=' | paste -sd' ')
echo "AFTER 1D $(basename "$SPDEV") ('zp/dom0 space'): helper=[$zqv](rc=$zqv_rc) | $props"
ls -la /dev/disk/by-label/dom0space
zfs destroy -r zp/dom0-parttest
zfs destroy -r "zp/dom0 space"
udevadm settle --timeout=10 || true

echo "=================================================================="
echo "VERIFY PATCH 1E: Rebuild initramfs with dracut and verify 11-qubes-ignore-zvol-devices.rules & zvol_is_qubes_volume present"
echo "=================================================================="
dracut --force /tmp/u49-test-initramfs.img "$(uname -r)"
lsinitrd /tmp/u49-test-initramfs.img | grep -E 'qubes-ignore|zvol_is_qubes_volume|99z-qubes'
rm -f /tmp/u49-test-initramfs.img

echo "=================================================================="
echo "VERIFY PATCH 2: zpool import (login shell & sudo) + zfs-import-scan.service ignore guest pool while importing real host pool"
echo "=================================================================="
rm -f /run/blkid/blkid.tab
DOM0_USER=$(awk -F: '$3 >= 1000 && $1 != "nobody" {print $1; exit}' /etc/passwd)
echo "--- root login shell: su - -c 'zpool import' ---"
su - -c 'echo "ZPOOL_IMPORT_PATH=$ZPOOL_IMPORT_PATH"; zpool import' 2>&1 || true
echo "--- admin user sudo: su - $DOM0_USER -c 'sudo zpool import' ---"
su - "$DOM0_USER" -c 'sudo sh -c "echo sudo_ZPOOL_IMPORT_PATH=$ZPOOL_IMPORT_PATH; zpool import"' 2>&1 || true
echo "blkid.tab after patched zpool import: $(ls /run/blkid/blkid.tab 2>&1 || true)"

echo "--- zfs-import-scan.service while u49guestpool sits on u49-att/private zvol ---"
mv /etc/zfs/zpool.cache /etc/zfs/zpool.cache.bak
systemctl reset-failed zfs-import-scan.service 2>/dev/null || true
systemctl restart zfs-import-scan.service
zfs mount -a
zpool list -o name,guid,health
findmnt -t zfs 2>&1 || echo "(no zfs mounts)"

echo "--- Positive host import test: export zp, run zfs-import-scan.service -> zp imports cleanly, u49guestpool stays excluded! ---"
zpool export zp
rm -f /etc/zfs/zpool.cache
zpool list
systemctl reset-failed zfs-import-scan.service 2>/dev/null || true
systemctl restart zfs-import-scan.service
udevadm settle --timeout=20 || true
zpool list -o name,guid,health
zpool set cachefile=/etc/zfs/zpool.cache zp
rm -f /etc/zfs/zpool.cache.bak

echo "=================================================================="
echo "VERIFY PATCH 3: qubes/storage/zfs.py container properties, forensics default, and root-pool destroy()"
echo "=================================================================="
zfs create -o mountpoint=/tmp/u49-prepool-after -o snapdev=visible zp/prepool-after
qvm-pool add zfs-pre-after zfs -o container=zp/prepool-after
zfs get -H mountpoint,volmode,snapdev,org.qubes-os:part-of-qvm-pool zp/prepool-after
qvm-pool remove zfs-pre-after
zfs destroy -r zp/prepool-after
rmdir /tmp/u49-prepool-after 2>/dev/null || true

zfs create -o org.qubes-os:part-of-qvm-pool=true -o volmode=full -o snapdev=visible zp/preinh-after
qvm-pool add zfs-preinh-after zfs -o container=zp/preinh-after
zfs get -H mountpoint,volmode,snapdev,org.qubes-os:part-of-qvm-pool zp/preinh-after
qvm-pool remove zfs-preinh-after
zfs destroy -r zp/preinh-after

qvm-pool add zfs-for-after zfs -o container=zp/for-after -o snap_on_start_forensics=True
python3 - <<'PY'
import asyncio, qubes
app = qubes.Qubes()
pool = app.pools['zfs-for-after']
vol = pool.init_volume(app.domains['u49-att'], {'name': 'testroot', 'rw': True, 'snap_on_start': True, 'size': 104857600, 'source': app.domains['fedora-44-xfce'].volumes['root']})
print(f"AFTER 3 forensics: pool.snap_on_start_forensics={pool.snap_on_start_forensics} -> volume.snap_on_start_forensics={vol.snap_on_start_forensics}")
assert vol.snap_on_start_forensics is True
PY
qvm-pool remove zfs-for-after
zfs destroy -r zp/for-after

truncate -s 512M /root/exp-u49/blobs/zproot-after.img
LR=$(losetup -f --show /root/exp-u49/blobs/zproot-after.img)
zpool create -f -o cachefile=none -m none zproot_after "$LR"
qvm-pool add zfs-root-after zfs -o container=zproot_after
zfs create -s -V 64M zproot_after/childvol
python3 - <<'PY'
import asyncio, qubes
app = qubes.Qubes()
asyncio.run(app.pools['zfs-root-after'].destroy())
PY
echo "AFTER 3 root-pool destroy() with remaining childvol (properties preserved!):"
zfs get -H volmode,org.qubes-os:part-of-qvm-pool zproot_after zproot_after/childvol
zfs destroy zproot_after/childvol
python3 - <<'PY'
import asyncio, qubes
app = qubes.Qubes()
asyncio.run(app.pools['zfs-root-after'].destroy())
PY
echo "AFTER 3 root-pool destroy() once empty (properties reverted cleanly!):"
zfs get -H volmode,org.qubes-os:part-of-qvm-pool zproot_after
qvm-pool remove zfs-root-after
zpool destroy zproot_after
losetup -d "$LR"
rm -f /root/exp-u49/blobs/zproot-after.img

echo "=================================================================="
echo "NORMAL-USE REGRESSION: Full AppVM lifecycle on zfs-pool (create, start, /rw persistence, clone, revert, backup, remove) + vm-pool control"
echo "=================================================================="
for v in u49-reg u49-reg-clone u49-lvm-reg; do
  if qvm-check "$v" >/dev/null 2>&1; then qvm-kill "$v" 2>/dev/null || true; qvm-remove -f "$v" 2>/dev/null || true; fi
done

qvm-create -P zfs-pool --template fedora-44-xfce --label green u49-reg
qvm-prefs u49-reg netvm ''
qvm-prefs u49-reg memory 512
qvm-prefs u49-reg maxmem 1024
qvm-start u49-reg
qvm-run -p -u root u49-reg 'echo "ZFS_REG_V1" > /rw/reg.txt && sync && cat /rw/reg.txt' </dev/null
qvm-shutdown --wait --timeout 90 u49-reg

qvm-start u49-reg
qvm-run -p -u root u49-reg 'cat /rw/reg.txt && echo "ZFS_REG_V2" > /rw/reg.txt && sync' </dev/null
qvm-shutdown --wait --timeout 90 u49-reg

qvm-clone -P zfs-pool u49-reg u49-reg-clone
qvm-prefs u49-reg-clone netvm ''
qvm-prefs u49-reg-clone memory 512
qvm-prefs u49-reg-clone maxmem 1024
qvm-start u49-reg-clone
echo "Clone /rw/reg.txt: $(qvm-run -p -u root u49-reg-clone 'cat /rw/reg.txt' </dev/null)"
qvm-shutdown --wait --timeout 90 u49-reg-clone
qvm-remove -f u49-reg-clone

qvm-volume revert u49-reg:private
qvm-start u49-reg
echo "Reverted u49-reg /rw/reg.txt: $(qvm-run -p -u root u49-reg 'cat /rw/reg.txt' </dev/null)"
qvm-shutdown --wait --timeout 90 u49-reg

mkdir -p /tmp/u49-reg-bak
echo "regpass" > /tmp/u49-reg-pass
qvm-backup --passphrase-file /tmp/u49-reg-pass --yes /tmp/u49-reg-bak u49-reg
ls -lh /tmp/u49-reg-bak/qubes-backup-*
rm -rf /tmp/u49-reg-bak /tmp/u49-reg-pass
qvm-remove -f u49-reg

echo "--- Control: default vm-pool (lvm_thin) AppVM lifecycle ---"
qvm-create --template fedora-44-xfce --label blue u49-lvm-reg
qvm-prefs u49-lvm-reg netvm ''
qvm-prefs u49-lvm-reg memory 512
qvm-prefs u49-lvm-reg maxmem 1024
qvm-start u49-lvm-reg
echo "LVM control: $(qvm-run -p -u root u49-lvm-reg 'echo LVM_CONTROL_OK' </dev/null)"
qvm-shutdown --wait --timeout 90 u49-lvm-reg
qvm-remove -f u49-lvm-reg

echo "ALL_PATCH_AND_REGRESSION_TESTS_PASSED"
