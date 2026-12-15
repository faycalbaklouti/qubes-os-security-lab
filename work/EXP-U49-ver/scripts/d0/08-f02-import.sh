#!/bin/bash
echo "### 08-f02-import $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
rpm -q zfs libzfs7 util-linux
EXT=$(readlink -f /dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_U49VEXTDISK)
echo "external disk: $EXT"
if ! zpool import -d /dev/disk/by-id 2>/dev/null | grep -q 'pool: extpool' && ! zpool list extpool >/dev/null 2>&1; then
  zpool create -f -o cachefile=none -m none extpool /dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_U49VEXTDISK
  zpool export extpool
fi
zpool list -H -o name
qvm-ls --raw-data --fields NAME,STATE e2e-u49v-att2
echo "e2e-u49v-att2 private volume -> $(readlink -f /dev/zvol/zp/qubes/e2e-u49v-att2/private)"
rm -f /run/blkid/blkid.tab
echo 1 > /sys/module/zfs/parameters/zfs_dbgmsg_enable
echo 0 > /proc/spl/kstat/zfs/dbgmsg
echo
echo "=== A. stock: the administrator lists pools to import: # zpool import"
zpool import 2>&1 | grep -v '^\s*$'
echo "--- ZFS kernel debug log during the listing (spa_tryimport loads each candidate pool):"
grep -E 'spa_tryimport|u49vguest' /proc/spl/kstat/zfs/dbgmsg | head -8
echo 0 > /sys/module/zfs/parameters/zfs_dbgmsg_enable
echo "--- zvols that libblkid probed while listing (/run/blkid/blkid.tab):"
grep -c '>/dev/zd' /run/blkid/blkid.tab 2>/dev/null
grep 'TYPE="zfs_member"' /run/blkid/blkid.tab 2>/dev/null
echo
echo "=== B. stock: the administrator imports the external pool with -a: # zpool import -a"
zpool import -a 2>&1; echo "rc=$?"
zpool list -H -o name,health
zpool status u49vguest 2>&1 | grep -E 'pool:|state:|zd[0-9]+|zvol' | head -4
echo "--- what dom0 now has mounted from the qube's pool:"
findmnt -o TARGET,SOURCE,FSTYPE,OPTIONS -t zfs
ls -la /usr/local/bin
zfs get -H -o property,value setuid,exec,devices u49vguest/bin
echo "root login shell resolves qvm-ls to: $(bash -lc 'command -v qvm-ls')"
echo "user login shell resolves qvm-ls to: $(sudo -u user bash -lc 'command -v qvm-ls')"
echo "--- the dom0 user then runs qvm-ls:"
sudo -u user bash -lc 'qvm-ls --raw-list | head -2' 2>&1
echo "--- cleanup"
zpool export u49vguest; echo "export u49vguest rc=$?"
zpool export extpool; echo "export extpool rc=$?"
findmnt -n /usr/local/bin || echo "/usr/local/bin: not a mount point"
echo "root login shell resolves qvm-ls to: $(bash -lc 'command -v qvm-ls')"
echo "zpool.cache entries left for the two pools: $(grep -a -o -E 'u49vguest|extpool' /etc/zfs/zpool.cache | sort -u | paste -sd' ')"
echo
echo "=== C. workaround: scan only persistent disk links: # zpool import -d /dev/disk/by-id"
rm -f /run/blkid/blkid.tab
zpool import -d /dev/disk/by-id 2>&1 | grep -v '^\s*$'
echo "--- # zpool import -d /dev/disk/by-id -a"
zpool import -d /dev/disk/by-id -a 2>&1; echo "rc=$?"
zpool list -H -o name,health
findmnt -n /usr/local/bin || echo "/usr/local/bin: not a mount point"
ls -la /run/blkid/blkid.tab 2>&1
zpool export extpool; echo "export extpool rc=$?"
zpool list -H -o name
