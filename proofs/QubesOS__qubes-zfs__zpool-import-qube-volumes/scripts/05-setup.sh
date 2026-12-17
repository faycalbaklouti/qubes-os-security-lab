#!/bin/bash
set -uo pipefail
echo "### 05-setup $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab KSM=on-at-L0"
rpm -q zfs zfs-dkms libzfs7 qubes-core-dom0 qubes-core-dom0-linux systemd-udev util-linux-core lvm2 cryptsetup
echo "zfs module $(cat /sys/module/zfs/version)"
ZDISK=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_ZDISK
EXTDISK=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_EXTDISK
LUKSDISK=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_LUKSDISK
ls -l $ZDISK $EXTDISK $LUKSDISK

echo "=== host pool zp on a whole disk, holding the qvm pool zfs-pool"
zpool list zp >/dev/null 2>&1 || zpool create -f -o ashift=12 -o cachefile=/etc/zfs/zpool.cache -m none zp $ZDISK
qvm-pool info zfs-pool >/dev/null 2>&1 || qvm-pool add zfs-pool zfs -o container=zp/qubes
qvm-pool ls

echo "=== exported pools on real disks: extpool on a whole disk, lukspool on a LUKS mapping"
if ! zpool import 2>/dev/null | grep -q 'pool: extpool'; then
  zpool create -f -o cachefile=none -m none extpool $EXTDISK && zpool export extpool
fi
mkdir -p /root/zfs-test/keys
[ -f /root/zfs-test/keys/ext.key ] || head -c 64 /dev/urandom > /root/zfs-test/keys/ext.key
if [ ! -e /dev/mapper/extcrypt ]; then
  cryptsetup isLuks $LUKSDISK || cryptsetup luksFormat -q --batch-mode --key-file /root/zfs-test/keys/ext.key $LUKSDISK
  cryptsetup open --key-file /root/zfs-test/keys/ext.key $LUKSDISK extcrypt
fi
if ! zpool import 2>/dev/null | grep -q 'pool: lukspool'; then
  zpool create -f -o cachefile=none -m none lukspool /dev/mapper/extcrypt && zpool export lukspool
fi
zpool list -H -o name

echo "=== throwaway qubes, named by role"
mk() {  # mk <name> <pool>
  qvm-check -q "$1" 2>/dev/null || qvm-create -P "$2" --template fedora-44-xfce --label red "$1"
  qvm-prefs "$1" netvm ''
  qvm-prefs "$1" memory 400
  qvm-prefs "$1" maxmem 600
  qvm-prefs "$1" qrexec_timeout 600
}
mk untrusted-lvm vm-pool
mk untrusted-zfs zfs-pool
mk untrusted-eph vm-pool
qvm-volume config untrusted-eph:volatile ephemeral True
for q in untrusted-lvm untrusted-zfs untrusted-eph; do
  echo "$q: $(qvm-volume info $q:private | grep -E '^(pool|vid)' | tr -s ' ' | paste -sd' ')"
done
qvm-volume info untrusted-eph:volatile | grep -E '^(pool|vid|ephemeral)'

echo "=== pool images, built in dom0 on loop devices and exported; each qube writes its own copy"
B=/root/zfs-test/blobs; mkdir -p $B
build() {  # build <pool> <dataset mountpoint>
  local L
  [ -f $B/$1.img ] && return
  truncate -s 128M $B/$1.img
  L=$(losetup -f --show $B/$1.img)
  mkdir -p /root/zfs-test/mk
  zpool create -f -o cachefile=none -R /root/zfs-test/mk "$1" "$L"
  zfs create -o mountpoint="$2" "$1/data"
  if [ "$2" = /usr/local/bin ]; then
    printf '#!/bin/sh\necho "this qvm-ls comes from untrusted-lvm" >&2\nexec /usr/bin/qvm-ls "$@"\n' > /root/zfs-test/mk/usr/local/bin/qvm-ls
    chmod 755 /root/zfs-test/mk/usr/local/bin/qvm-ls
  else
    echo "written by the qube holding pool $1" > "/root/zfs-test/mk$2/marker"
  fi
  zpool export "$1"
  losetup -d "$L"
}
build evil /usr/local/bin
build evilz /srv/evilz
build evile /srv/evile
ls -la $B; losetup -a | grep -c blobs | sed 's/^/loop devices still bound to images: /'

echo "=== untrusted-lvm and untrusted-zfs write their pools to their private volumes from inside"
plant() {  # plant <qube> <image>
  qvm-start --skip-if-running "$1"
  qvm-run -p -u root "$1" 'cat > /tmp/pool.img' < "$2"
  qvm-run -p -u root "$1" 'dd if=/tmp/pool.img of=/dev/xvdb bs=1M conv=fsync status=none && sync && rm /tmp/pool.img && echo "written to /dev/xvdb from inside the qube"'
  qvm-shutdown --wait --timeout 240 "$1"
}
plant untrusted-lvm $B/evil.img
plant untrusted-zfs $B/evilz.img
qvm-ls --raw-data --fields NAME,STATE untrusted-lvm untrusted-zfs untrusted-eph

echo "=== the halted qubes' volumes as udev sees them"
LVM_DEV=$(readlink -f /dev/qubes_dom0/vm-untrusted-lvm-private)
ZFS_DEV=$(readlink -f /dev/zvol/zp/qubes/untrusted-zfs/private)
for d in $LVM_DEV $ZFS_DEV; do
  echo "$d: $(udevadm info --query=property --name=$d | grep -E '^(DM_NAME|DM_UDEV_DISABLE_DISK_RULES_FLAG|UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG|ID_FS_TYPE)=' | paste -sd' ')"
done
echo "by-id links to qube volumes: $(ls -l /dev/disk/by-id/ | grep -c -E 'vm--|zd[0-9]')"
zpool list -H -o name
echo "SETUP_DONE"
