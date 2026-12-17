#!/bin/bash
ARM=${1:?arm label}
echo "### 06-arm $ARM $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} built %{BUILDTIME:date} on %{BUILDHOST}\n' zfs libzfs7 libzpool7 zfs-dkms
LIB=$(rpm -ql libzfs7 | grep 'libzfs\.so\.7\.')
echo "zfs module $(cat /sys/module/zfs/version); $(sha256sum $LIB)"
echo "libzfs reads DM_UDEV_DISABLE_DISK_RULES_FLAG: $(grep -c -a DM_UDEV_DISABLE_DISK_RULES_FLAG $LIB)"
rpm -V zfs libzfs7 libzpool7 libnvpair3 libuutil3 && echo "rpm -V: clean"
zpool list -H -o name | grep -q '^zp$' || zpool import -N zp
echo "imported: $(zpool list -H -o name | paste -sd' ')"
LUKSDISK=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_LUKSDISK
[ -e /dev/mapper/extcrypt ] || cryptsetup open --key-file /root/zfs-test/keys/ext.key $LUKSDISK extcrypt

offered() {
  local out
  rm -f /run/blkid/blkid.tab
  echo "# zpool import $*"
  out=$(zpool import "$@" 2>&1)
  echo "$out" | grep -v -E '^\s*$|^ *(id|state|action|config|status):|^\s+(The pool|the pool|Import)'
  echo "pools offered: $(echo "$out" | sed -n 's/^ *pool: //p' | sort | paste -sd' ')"
}
import_all() {
  echo "# zpool import -a"
  zpool import -a 2>&1; echo "rc=$?"
  echo "imported: $(zpool list -H -o name | sort | paste -sd' ')"
  findmnt -t zfs -o TARGET,SOURCE | grep -v -E '^TARGET' || echo "no ZFS datasets mounted"
  echo "the dom0 user runs qvm-ls:"
  sudo -u user bash -lc 'qvm-ls --raw-list | head -1' 2>&1
}
export_all() {
  for p in $(zpool list -H -o name | grep -v '^zp$'); do zpool export "$p" || echo "export $p failed"; done
  findmnt -n /usr/local/bin >/dev/null && echo "/usr/local/bin still mounted" || echo "after export: /usr/local/bin is not a mount point"
}
flags() {
  echo "$1: $(udevadm info --query=property --name=$1 2>&1 | grep -E '^(DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG)=|Unknown device|No such' | paste -sd' ')"
}

echo
echo "=== 1. qubes halted: untrusted-lvm (default LVM pool) and untrusted-zfs (ZFS pool) hold pools they wrote"
qvm-ls --raw-data --fields NAME,STATE untrusted-lvm untrusted-zfs untrusted-eph untrusted-file | paste -sd' '
echo 1 > /sys/module/zfs/parameters/zfs_dbgmsg_enable
echo 0 > /proc/spl/kstat/zfs/dbgmsg
offered
echo "pools the dom0 kernel loaded for this listing: $(grep -o 'spa_tryimport: importing [a-z]*' /proc/spl/kstat/zfs/dbgmsg | awk '{print $3}' | sort -u | paste -sd' ')"
echo 0 > /sys/module/zfs/parameters/zfs_dbgmsg_enable
offered -d /dev
offered -s
offered -d /dev/disk/by-id
import_all
export_all

echo
echo "=== 2. qubes running: untrusted-lvm (its -snap LV), untrusted-eph (writes evile to its encrypted volatile volume), untrusted-file (file-reflink pool, a loop device)"
qvm-start untrusted-lvm && qvm-start untrusted-eph && qvm-start untrusted-file
qvm-run -p -u root untrusted-eph 'cat > /dev/xvdc && sync && echo "evile written to /dev/xvdc from inside the qube"' < /root/zfs-test/blobs/evile.img
FILE_LOOP=$(losetup -a | grep 'pool-reflink' | grep 'untrusted-file' | grep 'private' | cut -d: -f1 | head -1)
echo "untrusted-file private volume: $(losetup -a | grep "^$FILE_LOOP:" | sed 's/([0-9]*)//')"
flags /dev/mapper/qubes_dom0-vm--untrusted--lvm--private--snap
flags "$(ls /dev/mapper/*untrusted--eph--volatile@crypt)"
flags "$FILE_LOOP"
offered
import_all
export_all
qvm-shutdown --wait --timeout 240 untrusted-lvm untrusted-eph untrusted-file

echo
echo "=== 3. a device that udev hasn't processed yet: a new LV named vm-*, created while udev's queue is stopped, holding pool evile"
(
  trap 'udevadm control --start-exec-queue' EXIT
  udevadm control --stop-exec-queue
  lvcreate --noudevsync -Wn -q -V 256M -T qubes_dom0/vm-pool -n vm-notready-private 2>&1
  MM=$(dmsetup info -c --noheadings -o major,minor qubes_dom0-vm--notready--private | tr -d ' ')
  NODE=/dev/dm-${MM#*:}
  dd if=/root/zfs-test/blobs/evile.img of=$NODE bs=1M conv=fsync status=none && echo "evile written to $NODE"
  test -e /run/udev/data/b$MM && echo "udev database entry for $NODE: present" || echo "udev database entry for $NODE: none (not processed yet)"
  offered
)
udevadm settle --timeout=120
flags "$(readlink -f /dev/qubes_dom0/vm-notready-private)"
lvremove -f -q qubes_dom0/vm-notready-private

echo
echo "=== 4. must keep working"
echo "# the user's own pools: whole disk (extpool), LUKS mapping (lukspool), ordinary LV (lvpool), zvol outside the qvm pool (zvpool)"
offered
echo "# a pool on a real disk, imported from a cache file"
zpool import -o cachefile=/root/zfs-test/test.cache extpool && cp /root/zfs-test/test.cache /root/zfs-test/test.cache.copy && zpool export extpool
zpool import -c /root/zfs-test/test.cache.copy -aN; echo "rc=$? imported: $(zpool list -H -o name | sort | paste -sd' ')"
zpool export extpool
rm -f /root/zfs-test/test.cache /root/zfs-test/test.cache.copy
echo "# a LUKS disk opened read-only (cryptsetup open --readonly), pool imported read-only"
cryptsetup close extcrypt && cryptsetup open --readonly --key-file /root/zfs-test/keys/ext.key $LUKSDISK extro && udevadm settle
flags "$(readlink -f /dev/mapper/extro)"
offered
zpool import -o readonly=on -N lukspool; echo "rc=$? imported: $(zpool list -H -o name | sort | paste -sd' ')"
zpool export lukspool
cryptsetup close extro && cryptsetup open --key-file /root/zfs-test/keys/ext.key $LUKSDISK extcrypt && udevadm settle
echo "# a pool on a regular file, imported with -d <dir> (how qubes-core-admin's ZFS tests build theirs)"
offered -d /root/zfs-test/filevdev
zpool import -d /root/zfs-test/filevdev -N filepool; echo "rc=$? imported: $(zpool list -H -o name | sort | paste -sd' ')"
zpool export filepool
echo "# the same file attached as a loop device in dom0 (udev rules mark every loop device)"
L=$(losetup -f --show /root/zfs-test/filevdev/f1); udevadm settle
flags "$L"
offered
losetup -d "$L"
echo "# a qube on the ZFS pool starts and runs"
qvm-start untrusted-zfs && qvm-run -p untrusted-zfs 'echo "untrusted-zfs runs, private volume $(lsblk -dno SIZE /dev/xvdb)"'
qvm-shutdown --wait --timeout 240 untrusted-zfs
zpool status -x zp
echo "datasets under zp/qubes: $(zfs list -H -o name -r zp/qubes | wc -l)"
echo "imported at the end: $(zpool list -H -o name | paste -sd' ')"
echo "ARM_DONE $ARM"
