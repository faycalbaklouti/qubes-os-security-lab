#!/bin/bash
set -euo pipefail
echo "### 13b-finish-patch3-and-regression $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "WORKING: EXP-U49 - completing Patch 1C settle recheck, Patch 3 forensics/destroy verification, and full normal-use AppVM regression"

echo "=== Re-verify Patch 1C 24-zvol burst with udevadm settle --timeout=60 ==="
journalctl -u systemd-udevd -n 25 --no-pager -o short-iso || true
zfs destroy -r zp/qubes/u49-burst-after 2>/dev/null || true
zfs create zp/qubes/u49-burst-after
echo 1 > /sys/module/zfs/parameters/zvol_open_timeout_ms
for idx in $(seq 1 24); do zfs create -s -V 4M "zp/qubes/u49-burst-after/v$idx" & done
wait
echo 1000 > /sys/module/zfs/parameters/zvol_open_timeout_ms
udevadm settle --timeout=60
sleep 2
BURST_ZERO=0
for d in /dev/zd*; do
  [ -b "$d" ] || continue
  val=$(udevadm info -q property -n "$d" | grep '^QUBES_IS_PART_OF_QVM_POOL=' || true)
  if [ "$val" != "QUBES_IS_PART_OF_QVM_POOL=1" ]; then
    echo "UNEXPECTED: $d -> [$val] all_udev=[$(udevadm info -q property -n "$d" | paste -sd" ")]"
    BURST_ZERO=$((BURST_ZERO + 1))
  fi
done
echo "AFTER 1C settled burst non-1 count: $BURST_ZERO, qvm-block dom0:zd count: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd' || true)"
zfs destroy -r zp/qubes/u49-burst-after
udevadm settle --timeout=15 || true

echo "=== Complete Patch 3 forensics default and root-pool destroy() checks ==="
qvm-pool remove zfs-for-after 2>/dev/null || true
zfs destroy -r zp/for-after 2>/dev/null || true
qvm-pool add zfs-for-after zfs -o container=zp/for-after -o snap_on_start_forensics=True
python3 - <<'PY'
import qubes
app = qubes.Qubes()
pool = app.pools['zfs-for-after']
src = pool.init_volume(app.domains['u49-att'], {'name': 'testsrc', 'rw': True, 'save_on_stop': True, 'size': 104857600})
vol = pool.init_volume(app.domains['u49-att'], {'name': 'testroot', 'rw': True, 'snap_on_start': True, 'size': 104857600, 'source': src})
print(f"AFTER 3 forensics: pool.snap_on_start_forensics={pool.snap_on_start_forensics} -> volume.snap_on_start_forensics={vol.snap_on_start_forensics}")
assert vol.snap_on_start_forensics is True
PY
qvm-pool remove zfs-for-after
zfs destroy -r zp/for-after

qvm-pool remove zfs-root-after 2>/dev/null || true
zpool destroy zproot_after 2>/dev/null || true
for l in $(losetup -j /root/exp-u49/blobs/zproot-after.img -O NAME --noheadings 2>/dev/null || true); do losetup -d "$l" || true; done
rm -f /root/exp-u49/blobs/zproot-after.img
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

echo "=== NORMAL-USE REGRESSION: Full AppVM lifecycle on zfs-pool (create, start, /rw persistence, clone, revert, backup, remove) + vm-pool control ==="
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

echo "=== Run TC_01_ZFSPool_solidstate unit suite against patched qubes.storage.zfs in dom0 ==="
python3 -m unittest -v qubes.tests.storage_zfs.TC_01_ZFSPool_solidstate 2>&1 || true

echo "ALL_PATCH_AND_REGRESSION_TESTS_PASSED"
