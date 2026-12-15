#!/bin/bash
echo "### 11-twopool-prep $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
zpool list zz-data >/dev/null 2>&1 || zpool import -d /dev/disk/by-id extpool zz-data
zfs create -o mountpoint=/srv/zz-data zz-data/files 2>/dev/null || true
dd if=/dev/urandom of=/srv/zz-data/blob bs=1M count=200 status=none
sync
zpool list -H -o name,size,alloc,cachefile
echo "pools recorded in /etc/zfs/zpool.cache: $(grep -a -o -E 'zz-data|zp' /etc/zfs/zpool.cache | sort -u | paste -sd' ')"
echo "options zfs zfs_dbgmsg_enable=1" > /etc/modprobe.d/u49v-dbgmsg.conf
cat /etc/modprobe.d/u49v-dbgmsg.conf
