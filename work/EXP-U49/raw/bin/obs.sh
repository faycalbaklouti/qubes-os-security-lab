#!/bin/bash
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) kernel=$(uname -r) tag=${TAG:-none} env=nested-lab-u49-on-e2e1 KSM=on-at-L0"
echo "## versions: $(rpm -q zfs zfs-dkms qubes-core-dom0 qubes-core-dom0-linux systemd-udev lvm2 util-linux | paste -sd' ') zfs-kmod=$(cat /sys/module/zfs/version 2>/dev/null)"
echo "## running qubes: $(qvm-ls --running --raw-list 2>/dev/null | paste -sd' ')"
echo "## zpool list"; zpool list -o name,guid,size,health,cachefile 2>&1
echo "## zvols: device, dataset, volmode, pool flag, partitions, udev properties, first bytes as dom0 sees them"
for sys in /sys/block/zd*; do
  [ -e "$sys" ] || continue
  d=/dev/${sys##*/}
  ds=$(/usr/lib/udev/zvol_id "$d" 2>&1)
  vm=$(zfs get -H -o value volmode "$ds" 2>&1); fl=$(zfs get -H -o value,source org.qubes-os:part-of-qvm-pool "$ds" 2>&1 | paste -sd' ')
  parts=$(ls -d $sys/zd*p* 2>/dev/null | xargs -r -n1 basename | paste -sd' ')
  echo "-- $d dataset=$ds volmode=$vm flag=[$fl] size=$(( $(cat $sys/size) * 512 )) ro=$(cat $sys/ro) partitions=[${parts}]"
  echo "   udev: $(udevadm info -q property -n "$d" 2>&1 | grep -E '^(ID_FS_|ID_PART_|DM_UDEV_DISABLE|UDEV_DISABLE_PERSISTENT|QUBES_|UDISKS_|SYSTEMD_READY|DEVLINKS)' | paste -sd' ')"
  echo "   bytes: lvm@512=$(dd if="$d" bs=512 skip=1 count=1 status=none 2>/dev/null | head -c 8 | tr -c '[:print:]' '.') md@4096=$(dd if="$d" bs=4096 skip=1 count=1 status=none 2>/dev/null | head -c 4 | od -An -tx1 | tr -d ' ') gpt@512=$(dd if="$d" bs=512 skip=1 count=1 status=none 2>/dev/null | head -c 8 | tr -c '[:print:]' '.') ext@1080=$(dd if="$d" bs=1 skip=1080 count=2 status=none 2>/dev/null | od -An -tx1 | tr -d ' ') btrfs@65600=$(dd if="$d" bs=1 skip=65600 count=8 status=none 2>/dev/null | tr -c '[:print:]' '.') zfslabel=$(dd if="$d" bs=1024 skip=16 count=112 status=none 2>/dev/null | tr -c '[:print:]' '\n' | grep -m1 -A1 '^name$' | tail -1)"
  for p in $parts; do
    echo "   part /dev/$p: $(udevadm info -q property -n /dev/$p 2>&1 | grep -E '^(ID_FS_|ID_PART_ENTRY_NAME|ID_PART_ENTRY_UUID|DM_UDEV_DISABLE|UDEV_DISABLE_PERSISTENT|QUBES_|DEVLINKS)' | paste -sd' ')"
  done
done
echo "## lsblk -f (zd only)"; lsblk -f -o NAME,FSTYPE,LABEL,UUID 2>&1 | grep -E 'zd|NAME'
echo "## /dev/disk links that point at zvols"
for l in /dev/disk/*/*; do t=$(readlink -f "$l"); case "$t" in /dev/zd*) echo "$l -> $t";; esac; done
echo "## qvm-block ls (dom0 zd entries) and QubesDB"
qvm-block ls 2>&1 | grep -E 'dom0:zd' | head -20; echo "qvm-block dom0:zd count: $(qvm-block ls 2>/dev/null | grep -c 'dom0:zd')"
qubesdb-list /qubes-block-devices/ 2>/dev/null | grep -E '^zd' | head -5
echo "## lvm: devices file $(ls /etc/lvm/devices/system.devices 2>/dev/null || echo absent)"
echo "# pvs (default config)"; pvs --nohints -o pv_name,vg_name,pv_uuid 2>&1
echo "# vgs (default config)"; vgs --nohints -o vg_name,vg_uuid,pv_count,lv_count 2>&1
echo "# pvs with the devices file switched off for this one command (what an install without the file sees)"; pvs --nohints --config devices/use_devicesfile=0 -o pv_name,vg_name,pv_uuid 2>&1
echo "# guest LVs active in dom0"; lvs --nohints --config devices/use_devicesfile=0 -o vg_name,lv_name,lv_active 2>&1 | grep -v -E ' vm-|pool|[[:space:]]root[[:space:]]+active|swap' | head
echo "## lvm online state"; ls /run/lvm/pvs_online /run/lvm/vgs_online 2>&1 | head
echo "## /proc/mdstat"; cat /proc/mdstat
echo "## btrfs devices registered in the kernel"; for f in /sys/fs/btrfs/*/devices/*; do [ -e "$f" ] && echo "$f -> $(readlink -f "$f")"; done 2>/dev/null | head; ls /sys/fs/btrfs 2>/dev/null | paste -sd' '
echo "## blkid cache file"; ls -la /run/blkid/blkid.tab 2>&1; grep -c . /run/blkid/blkid.tab 2>/dev/null; grep -E 'zd[0-9]' /run/blkid/blkid.tab 2>/dev/null | head -5
echo "## mounts of type zfs"; findmnt -t zfs -o TARGET,SOURCE 2>&1 | head
echo "## journal since ${SINCE:-boot}: zed, zfs, lvm, md, btrfs"
if [ -n "${SINCE:-}" ]; then J="--since=$SINCE"; else J="-b"; fi
journalctl $J --no-pager -o short-iso 2>/dev/null | grep -iE 'zed\[|zfs|zpool|md/raid|mdadm|md[0-9]+:|pvscan|lvm|duplicate|btrfs|vgchange' | grep -v -E 'audit:|AVC|qubesd|sudo|zfs-install|exp-u49' | tail -${JLINES:-25}
