#!/bin/bash
set -uo pipefail
echo "### 05b-setup-more $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
rpm -q zfs libzfs7
zpool list -H -o name | grep -q '^zp$' || zpool import -N zp
B=/root/zfs-test/blobs

echo "=== a pool image for the file-reflink qube"
if [ ! -f $B/evilf.img ]; then
  truncate -s 128M $B/evilf.img
  L=$(losetup -f --show $B/evilf.img)
  mkdir -p /root/zfs-test/mk
  zpool create -f -o cachefile=none -R /root/zfs-test/mk evilf "$L"
  zfs create -o mountpoint=/srv/evilf evilf/data
  echo "written by the qube holding pool evilf" > /root/zfs-test/mk/srv/evilf/marker
  zpool export evilf
  losetup -d "$L"
fi

echo "=== a file-reflink pool (the default on Btrfs and XFS installs) and a qube in it"
mkdir -p /var/lib/qubes/pool-reflink
qvm-pool info reflinkpool >/dev/null 2>&1 || qvm-pool add reflinkpool file-reflink -o dir_path=/var/lib/qubes/pool-reflink -o setup_check=False
qvm-check -q untrusted-file 2>/dev/null || qvm-create -P reflinkpool --template fedora-44-xfce --label red untrusted-file
qvm-prefs untrusted-file netvm ''
qvm-prefs untrusted-file memory 400
qvm-prefs untrusted-file maxmem 600
qvm-prefs untrusted-file qrexec_timeout 600
echo "untrusted-file: $(qvm-volume info untrusted-file:private | grep -E '^(pool|vid)' | tr -s ' ' | paste -sd' ')"
qvm-start --skip-if-running untrusted-file
qvm-run -p -u root untrusted-file 'cat > /tmp/pool.img' < $B/evilf.img
qvm-run -p -u root untrusted-file 'dd if=/tmp/pool.img of=/dev/xvdb bs=1M conv=fsync status=none && sync && rm /tmp/pool.img && echo "written to /dev/xvdb from inside the qube"'
qvm-shutdown --wait --timeout 240 untrusted-file

echo "=== the user's own pools on an ordinary LV, a zvol outside the qvm pool and a regular file"
lvs qubes_dom0/zfsdata >/dev/null 2>&1 || lvcreate -q -V 256M -T qubes_dom0/vm-pool -n zfsdata
zfs list -H zp/plain >/dev/null 2>&1 || zfs create -V 256M zp/plain
mkdir -p /root/zfs-test/filevdev
[ -f /root/zfs-test/filevdev/f1 ] || truncate -s 128M /root/zfs-test/filevdev/f1
udevadm settle
offered=$(zpool import 2>/dev/null; zpool import -d /root/zfs-test/filevdev 2>/dev/null)
echo "$offered" | grep -q 'pool: lvpool' || { zpool create -f -o cachefile=none -m none lvpool /dev/qubes_dom0/zfsdata && zpool export lvpool; }
echo "$offered" | grep -q 'pool: zvpool' || { zpool create -f -o cachefile=none -m none zvpool /dev/zvol/zp/plain && zpool export zvpool; }
echo "$offered" | grep -q 'pool: filepool' || { zpool create -f -o cachefile=none -m none filepool /root/zfs-test/filevdev/f1 && zpool export filepool; }
for d in /dev/qubes_dom0/zfsdata /dev/zvol/zp/plain; do
  r=$(readlink -f $d)
  echo "$d ($r): $(udevadm info --query=property --name=$r | grep -E '^(DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|QUBES_IS_PART_OF_QVM_POOL)=' | paste -sd' ')"
done
zpool list -H -o name
echo "SETUP_MORE_DONE"
