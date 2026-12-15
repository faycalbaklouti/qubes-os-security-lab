#!/bin/bash
set -euo pipefail
echo "### 10c-pool-edge-cases $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49-on-e2e1 KSM=on-at-L0"

echo "--- 7a-mounted: Pre-existing dataset with non-none mountpoint (/tmp/u49-prepool-mnt) ---"
zfs destroy -r zp/prepool 2>/dev/null || true
zfs create -o mountpoint=/tmp/u49-prepool-mnt zp/prepool
qvm-pool add zfs-pre zfs -o container=zp/prepool
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zp/prepool
qvm-create -P zfs-pre --template fedora-44-xfce --label gray u49-prevm
zfs list -r -o name,type,mountpoint,mounted,volmode,org.qubes-os:part-of-qvm-pool zp/prepool
findmnt -t zfs 2>&1 || true
qvm-remove -f u49-prevm
qvm-pool remove zfs-pre
zfs destroy -r zp/prepool 2>/dev/null || true
rmdir /tmp/u49-prepool-mnt 2>/dev/null || true

echo "--- 7c: ZFSPool.destroy() on root zpool (DESTROY_ROOT_POOLS=False) stripping volmode=dev and org.qubes-os:part-of-qvm-pool ---"
qvm-pool remove zfs-rootp 2>/dev/null || true
zpool destroy zproot 2>/dev/null || true
for l in $(losetup -j /root/exp-u49/blobs/zproot.img -O NAME --noheadings 2>/dev/null || true); do losetup -d "$l" || true; done
rm -f /root/exp-u49/blobs/zproot.img
truncate -s 512M /root/exp-u49/blobs/zproot.img
LR=$(losetup -f --show /root/exp-u49/blobs/zproot.img)
zpool create -f -o cachefile=none -m none zproot "$LR"
qvm-pool add zfs-rootp zfs -o container=zproot
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zproot
zfs create -s -V 160M zproot/leftover-vol
udevadm settle --timeout=15 || true
ZRDEV=$(readlink -f /dev/zvol/zproot/leftover-vol)
/root/exp-u49/bin/guest-mk-gpt16.sh "$ZRDEV" /root/exp-u49/blobs/pv-qubes_dom0.img /root/exp-u49/blobs/md-u25.img /root/exp-u49/blobs/btrfs-real-dom0-uuid.img || true
echo "Before qvm-pool remove zfs-rootp:"
ls -la /dev/zd* 2>&1
SINCE_7C=$(date '+%F %T')
qvm-pool remove zfs-rootp
udevadm settle --timeout=15 || true
sleep 2
echo "After qvm-pool remove zfs-rootp (DESTROY_ROOT_POOLS=False kept zproot/leftover-vol, stripped volmode=dev & pool flag):"
zfs get -H mountpoint,volmode,org.qubes-os:part-of-qvm-pool zproot zproot/leftover-vol
ls -la /dev/zd* 2>&1
partprobe "$ZRDEV" 2>&1 || true
udevadm settle --timeout=15 || true
sleep 2
echo "After partprobe (or re-import) following qvm-pool remove zfs-rootp:"
ls -la /dev/zd* 2>&1
SINCE="$SINCE_7C" TAG=t10c-after-rootpool-remove bash /root/exp-u49/bin/obs.sh
for md in /dev/md*; do
  [ -b "$md" ] && mdadm --stop "$md" 2>&1 || true
done
for f in /run/lvm/pvs_online/*; do
  [ -e "$f" ] || continue
  case "$(basename "$f")" in
    s6wpbX*) ;;
    *) echo "Removing test guest PV online marker: $f"; rm -f "$f" ;;
  esac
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
