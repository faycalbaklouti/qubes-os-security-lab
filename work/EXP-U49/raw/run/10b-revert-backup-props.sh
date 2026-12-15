#!/bin/bash
set -euo pipefail
echo "### 10b-revert-backup-props $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "WORKING: EXP-U49 - testing ephemeral_volatile, qvm-volume revert, qvm-backup, and pool container properties"

echo "=================================================================="
echo "STEP 6 (before revert): Test ephemeral_volatile=True on zfs-pool with u49-clone"
echo "=================================================================="
qvm-pool set zfs-pool -o ephemeral_volatile=True
qvm-prefs u49-clone netvm ''
qvm-prefs u49-clone memory 512
qvm-prefs u49-clone maxmem 1024
bash /root/exp-u49/bin/audit.sh t10_ephem arm
qvm-start u49-clone
sleep 2
echo "--- Check /dev/mapper/vm-volatile-* device and udev properties ---"
ls -la /dev/mapper/*volatile* 2>&1 || true
for m in /dev/mapper/vm-volatile-*; do
  [ -e "$m" ] || continue
  udevadm info -q property -n "$m" | grep -E '^(DM_|UDEV_DISABLE|ID_FS_|QUBES_|UDISKS_|SYSTEMD_READY)' || true
done
qvm-run -p -u root u49-clone 'swapoff /dev/xvdc1 2>/dev/null || true; cat > /tmp/pv.img && dd if=/tmp/pv.img of=/dev/xvdc bs=1M count=2 conv=notrunc,fsync status=none && sync' < /root/exp-u49/blobs/pv-qubes_dom0.img
sleep 1
TAG=t10-ephem-running bash /root/exp-u49/bin/obs.sh
bash /root/exp-u49/bin/audit.sh t10_ephem report
qvm-shutdown --wait --timeout 90 u49-clone
qvm-pool set zfs-pool -o ephemeral_volatile=False
qvm-remove -f u49-clone
sleep 1

echo "=================================================================="
echo "STEP 4: Test qvm-volume revert u49-att:private (rolling back from pv-qubes_dom0 to u49guestpool)"
echo "=================================================================="
qvm-volume info u49-att:private
bash /root/exp-u49/bin/audit.sh t10_revert arm
qvm-volume revert u49-att:private
udevadm settle --timeout=10 || true
sleep 1
TAG=t10-after-revert bash /root/exp-u49/bin/obs.sh
bash /root/exp-u49/bin/audit.sh t10_revert report
echo "--- Check zpool import after revert back to u49guestpool ---"
zpool import 2>&1 || true

echo "=================================================================="
echo "STEP 5: Test qvm-backup on u49-att (creates temporary .exported/<rand> cloned zvol in dom0)"
echo "=================================================================="
rm -rf /tmp/u49-bak
mkdir -p /tmp/u49-bak
echo "u49testbackuppass" > /tmp/u49-bpass
bash /root/exp-u49/bin/audit.sh t10_backup arm
qvm-backup --passphrase-file /tmp/u49-bpass --yes /tmp/u49-bak u49-att
udevadm settle --timeout=10 || true
sleep 1
echo "--- Datasets after qvm-backup ---"
zfs list -r -t all -o name,type,mountpoint,volmode,org.qubes-os:part-of-qvm-pool zp/qubes
TAG=t10-after-backup bash /root/exp-u49/bin/obs.sh
bash /root/exp-u49/bin/audit.sh t10_backup report
rm -rf /tmp/u49-bak /tmp/u49-bpass

echo "=================================================================="
echo "STEP 7: Test ZFSPool container & pool property edge cases"
echo "=================================================================="
echo "--- 7a: Pre-existing dataset without QUBES_POOL_FLAG (default mountpoint=/zp/prepool) ---"
zfs create zp/prepool
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zp/prepool
qvm-pool add zfs-pre zfs -o container=zp/prepool
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zp/prepool
qvm-create -P zfs-pre --template fedora-44-xfce --label gray u49-prevm
zfs list -r -o name,type,mountpoint,mounted,volmode,org.qubes-os:part-of-qvm-pool zp/prepool
findmnt -t zfs 2>&1 || true
qvm-remove -f u49-prevm
qvm-pool remove zfs-pre
zfs destroy -r zp/prepool 2>/dev/null || true

echo "--- 7b: Pre-existing dataset inheriting org.qubes-os:part-of-qvm-pool=true with volmode=full ---"
zfs create -o org.qubes-os:part-of-qvm-pool=true -o volmode=full zp/preinh
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zp/preinh
qvm-pool add zfs-preinh zfs -o container=zp/preinh
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zp/preinh
qvm-pool remove zfs-preinh
zfs destroy -r zp/preinh 2>/dev/null || true

echo "--- 7c: ZFSPool.destroy() on root zpool (DESTROY_ROOT_POOLS=False) stripping volmode=dev and org.qubes-os:part-of-qvm-pool ---"
truncate -s 256M /root/exp-u49/blobs/zproot.img
LR=$(losetup -f --show /root/exp-u49/blobs/zproot.img)
zpool create -f -o cachefile=none -m none zproot "$LR"
qvm-pool add zfs-rootp zfs -o container=zproot
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zproot
zfs create -V 140M zproot/leftover-vol
udevadm settle --timeout=10 || true
ZRDEV=$(readlink -f /dev/zvol/zproot/leftover-vol)
/root/exp-u49/bin/guest-mk-gpt16.sh "$ZRDEV" /root/exp-u49/blobs/pv-qubes_dom0.img /root/exp-u49/blobs/md-u25.img /root/exp-u49/blobs/btrfs-real-dom0-uuid.img || true
echo "Before qvm-pool remove zfs-rootp:"
ls -la /dev/zd* 2>&1
qvm-pool remove zfs-rootp
udevadm settle --timeout=10 || true
sleep 2
echo "After qvm-pool remove zfs-rootp (DESTROY_ROOT_POOLS=False kept zproot/leftover-vol, stripped volmode=dev & pool flag!):"
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zproot zproot/leftover-vol
# Trigger udev change/add or check partitions immediately
ls -la /dev/zd* 2>&1
TAG=t10-after-rootpool-remove bash /root/exp-u49/bin/obs.sh
for md in /dev/md*; do
  [ -b "$md" ] && mdadm --stop "$md" 2>/dev/null || true
done
zpool destroy zproot
losetup -d "$LR"
rm -f /root/exp-u49/blobs/zproot.img

echo "--- 7d: snap_on_start_forensics pool setting vs init_volume ---"
qvm-pool set zfs-pool -o snap_on_start_forensics=True
python3 - <<'PY'
import qubes
app = qubes.Qubes()
pool = app.pools['zfs-pool']
vol = pool.init_volume(app.domains['u49-att'], {'name': 'testroot', 'rw': True, 'snap_on_start': True, 'size': 104857600, 'source': app.domains['fedora-44-xfce'].volumes['root']})
print(f"pool.snap_on_start_forensics={pool.snap_on_start_forensics} -> volume.snap_on_start_forensics={vol.snap_on_start_forensics}")
PY
qvm-pool set zfs-pool -o snap_on_start_forensics=False
