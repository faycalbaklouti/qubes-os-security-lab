#!/bin/bash
echo "### 07-after-boot $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) env=nested-lab-u49v-on-aws3 KSM=on-at-L0"
systemctl is-active zfs-import-cache.service zfs-import-scan.service zfs-mount.service zfs-volume-wait.service qubesd.service 2>&1 | paste -sd' '
journalctl -b -q --no-pager -u zfs-import-cache.service | tail -3
journalctl -b -q --no-pager | grep -E 'ordering cycle|deleted to break' | head -8
for i in $(seq 1 60); do [ $(ls /sys/class/block | grep -c '^zd') -ge 200 ] && break; sleep 5; done
udevadm settle --timeout=600
BOOTSTART=$(journalctl -b -q --no-pager -o short-iso | head -1 | awk '{print $1}')
echo "boot journal starts $BOOTSTART"
bash /root/exp-u49-ver/run/obs-f01.sh after-boot "$(date -d "$BOOTSTART" '+%F %T')"
if [ -r /proc/spl/kstat/zfs/dbgmsg ]; then
  echo "--- ZFS debug log: pool imports at boot"
  grep -E 'spa_import\(\)|spa_load\((zp|zz-data), config trusted\): (LOADING|LOADED)' /proc/spl/kstat/zfs/dbgmsg | head -12
fi
echo "--- F02 control: pools imported at boot (expect only the host pools)"
zpool list -H -o name,health
findmnt -n /usr/local/bin || echo "/usr/local/bin: not a mount point"
ls -la /run/blkid/blkid.tab 2>&1
