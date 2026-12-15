#!/bin/bash
# EXP-U32 dom0 helper: record what dom0 did after a card was inserted.  Usage: u32-observe.sh <tag>
set -u
TAG=${1:?tag}
D=/root/completion-20261212/EXP-U32/$TAG
since=$(cat "$D/armed-at-local")
udevadm settle -t 60
sleep "${SETTLE_EXTRA:-15}"
kill "$(cat "$D/udev-monitor.pid")" 2>/dev/null
{
echo "### EXP-U32 observation $TAG"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) now=$(date -u +%FT%TZ) armed=$(cat "$D/armed-at")"
echo; echo "### kernel log since arming"
journalctl -k --since "$since" --no-pager -o short-monotonic | grep -v -E 'audit: type=(1300|1302|1307|1327)' | tail -n 80
echo; echo "### lsblk"
lsblk -o NAME,MAJ:MIN,SIZE,RM,TYPE,FSTYPE,LABEL,UUID,MOUNTPOINTS
echo; echo "### udev properties of card devices (the ID_FS_* values come from udev's blkid builtin)"
for dev in $(ls /dev/mmcblk* /dev/md[0-9]* /dev/md/* 2>/dev/null | grep -v -E 'boot|rpmb'); do
  echo "--- $dev"
  udevadm info --query=property --name="$dev" | grep -E '^(DEVNAME|DEVTYPE|ID_FS_|ID_PART_|ID_SERIAL|ID_NAME|ID_DRIVE|UDISKS_|SYSTEMD_|DM_UDEV|UDEV_DISABLE|LVM_|MD_|ID_PATH=|DEVLINKS|TAGS|QUBES)' | sort
done
echo; echo "### /dev/disk/by-uuid and by-label (who owns dom0's UUIDs now)"
ls -l /dev/disk/by-uuid/ /dev/disk/by-label/ 2>/dev/null | sed 1d
echo; echo "### LVM as dom0 sees it (pvs -a, vgs, lvs)"
pvs -a -o pv_name,vg_name,pv_uuid,dev_size 2>&1
vgs -o vg_name,vg_uuid,pv_count,lv_count,vg_attr 2>&1
lvs -a -o lv_name,vg_name,lv_attr,lv_size,devices 2>&1 | head -40
echo; echo "### LVM devices file and its use"
lvmconfig devices/use_devicesfile 2>&1; cat /etc/lvm/devices/system.devices 2>&1 | grep -v '^#'
echo; echo "### lvm-activate units, pvs_online, dm table"
systemctl list-units --all --no-pager --plain 'lvm-activate-*' 'mdadm*' 'mdmon*' 2>&1 | head -20
ls -la /run/lvm/pvs_online /run/lvm/vgs_online 2>&1 | head -20
dmsetup ls 2>&1
echo; echo "### md"
cat /proc/mdstat
echo; echo "### btrfs devices known to the kernel"
btrfs filesystem show 2>&1 | head -20
ls /sys/fs/btrfs 2>&1
echo; echo "### cryptsetup / LUKS mappings"
ls -la /dev/mapper
echo; echo "### mounts touching the card"
findmnt -rn -o TARGET,SOURCE,FSTYPE,OPTIONS | grep -E 'mmcblk|/md|/media|/run/media|u32' || echo "(none)"
echo; echo "### udisks view of the card"
udisksctl dump 2>/dev/null | awk '/^\/org\/freedesktop\/UDisks2\/block_devices\/mmcblk|^\/org\/freedesktop\/UDisks2\/block_devices\/md/{p=1} /^$/{p=0} p' | grep -E '^/org|Device:|HintAuto|HintIgnore|HintSystem|IdType|IdLabel|IdUUID|MountPoints|CleartextDevice|CryptoBackingDevice|Drive:|Removable|MediaRemovable|ConnectionBus|Symlinks' | head -80
echo; echo "### Qubes view: dom0 block devices offered to qubes (qvm-block list)"
timeout 60 qvm-block list 2>&1 | head -40
echo; echo "### journal (non-kernel) since arming"
journalctl --since "$since" --no-pager -o short-iso _TRANSPORT=syslog + _TRANSPORT=journal + _TRANSPORT=stdout 2>/dev/null | grep -v -E 'audit\[|sshd|pam_unix|session-|Accepted publickey|systemd-logind|qubesd.*(GET|POST)' | tail -n 80
echo; echo "### audit: programs that opened a card device node (key u32dev)"
ausearch -k u32dev --start "$(date -d "$since" '+%m/%d/%Y %H:%M:%S')" -i 2>/dev/null | grep -oE 'comm=[^ ]* exe=[^ ]*' | sort | uniq -c
echo; echo "### audit: watched programs executed (key u32exec)"
ausearch -k u32exec --start "$(date -d "$since" '+%m/%d/%Y %H:%M:%S')" -i 2>/dev/null | grep -E '^type=EXECVE' | sed -E 's/^type=EXECVE msg=audit\([^)]*\) : //' | sort | uniq -c | head -40
echo; echo "### udev monitor (UDEV events, summary)"
grep -E '^UDEV|^KERNEL' "$D/udev-monitor.txt" | awk '{print $1, $3, $4}' | sort | uniq -c | head -60
echo; echo "### udev monitor, properties of interest"
grep -E '^(ID_FS_TYPE|ID_FS_LABEL|ID_FS_UUID|UDISKS_|SYSTEMD_READY|LVM_|MD_LEVEL|ID_PART_TABLE_TYPE)=' "$D/udev-monitor.txt" | sort | uniq -c | head -60
} > "$D/observe.txt" 2>&1
echo "wrote $D/observe.txt ($(wc -l < "$D/observe.txt") lines)"
