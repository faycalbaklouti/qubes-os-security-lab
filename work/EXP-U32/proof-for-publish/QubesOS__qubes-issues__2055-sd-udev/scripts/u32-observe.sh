#!/bin/bash
# EXP-U32 dom0 helper: record what dom0 did after a card was inserted.  Usage: u32-observe.sh <tag>
set -u
TAG=${1:?tag}
D=/root/completion-20261212/EXP-U32/$TAG
since="@$(date -d "$(cat "$D/armed-at")" +%s)"
udevadm settle -t "${SETTLE_TIMEOUT:-180}"
sleep "${SETTLE_EXTRA:-20}"
until="@$(date +%s)"
systemctl stop u32-udevmon.service 2>/dev/null
DUSER=user
DUID=$(id -u $DUSER)
CARDS=$(ls /dev/mmcblk* /dev/md[0-9]* /dev/md/* 2>/dev/null | grep -v -E 'boot|rpmb')
{
echo "### EXP-U32 observation $TAG"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) kernel=$(uname -r) now=$(date -u +%FT%TZ) armed=$(cat "$D/armed-at")"
echo "environment: nested Qubes OS 4.3.2 lab on the lab host, KSM on at L0"
echo; echo "### kernel log since arming (audit records left out)"
journalctl -k --since "$since" --no-pager -o short-monotonic | grep -v -E 'audit[:(]|kauditd_printk_skb' | tail -n 120
echo; echo "### lsblk (dom0 VM volumes left out)"
lsblk -o NAME,MAJ:MIN,SIZE,RM,TYPE,FSTYPE,LABEL,UUID,MOUNTPOINTS | grep -v -E 'qubes_dom0-vm--'
echo; echo "### mmc card devices (sysfs type and removable)"
for m in /sys/bus/mmc/devices/*; do [ -e "$m" ] && echo "$(basename "$m") type=$(cat "$m/type" 2>/dev/null) removable=$(cat "$m/removable" 2>/dev/null)"; done
echo; echo "### udev properties of card devices (ID_FS_* come from udev's blkid builtin)"
for dev in $CARDS; do
  echo "--- $dev"
  udevadm info --query=property --name="$dev" | grep -E '^(DEVNAME|DEVTYPE|ID_FS_|ID_PART_ENTRY_(NUMBER|TYPE|NAME)|ID_PART_TABLE_TYPE|ID_BTRFS_READY|ID_DRIVE|UDISKS_|SYSTEMD_|DM_UDEV|UDEV_DISABLE|LVM_|MD_|ID_PATH=|DEVLINKS|TAGS|QUBES)' | sort
done
echo; echo "### /dev/disk symlinks for the card and for dom0's own root, /boot, swap and LUKS UUIDs"
ls -l /dev/disk/by-uuid/ /dev/disk/by-label/ /dev/disk/by-partlabel/ 2>/dev/null | grep -E 'mmcblk|md|31984903|6bdbdbac|25449812|40b2c296|^/dev'
echo; echo "### mounts and swap"
findmnt -rn -o TARGET,SOURCE,FSTYPE | grep -E ' /dev/(mmcblk|md)|^/boot |^/ ' ; swapon --show
systemctl show -p What,Where,ActiveState boot.mount 2>/dev/null | paste -sd' '
echo; echo "### LVM as dom0 sees it (dom0 VM volumes left out)"
pvs -a -o pv_name,vg_name,pv_uuid,dev_size 2>&1
vgs -o vg_name,vg_uuid,pv_count,lv_count,vg_attr 2>&1
lvs -a -o lv_name,vg_name,lv_attr,lv_size,devices 2>&1 | grep -v -E ' vm-'
echo; echo "### diagnostic only: what LVM sees without the devices file (the initramfs has none)"
pvs --devicesfile "" -o pv_name,vg_name,vg_uuid 2>&1
echo; echo "### device-mapper tables not belonging to dom0's own LUKS/LVM"
dmsetup ls 2>&1 | grep -v -E '^(qubes_dom0-|luks-40b2c296)' || echo "(none)"
echo; echo "### md"
cat /proc/mdstat; mdadm --detail --scan 2>&1
systemctl list-units --all --no-pager --plain --no-legend 'mdadm-last-resort@*' 'mdmon@*' 'lvm-activate-*' 2>&1
echo; echo "### udisks view of the card"
udisksctl dump 2>/dev/null | awk '/^\/org\/freedesktop\/UDisks2\/block_devices\/(mmcblk|md)/{p=1} /^$/{p=0} p' | grep -E '^/org|Device:|HintAuto|HintIgnore|HintSystem|IdType|IdLabel|IdUUID|MountPoints|CleartextDevice|Symlinks' | head -120
echo; echo "### desktop: volumes the user's gvfs session offers (gio mount -li)"
runuser -u $DUSER -- env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$DUID/bus DISPLAY=:0 gio mount -li 2>&1 | grep -E "Drive|Volume|Mount|should_automount|can_mount|unix-device|label|uuid" | head -60
echo; echo "### Qubes view: dom0 block devices offered to qubes (qvm-block list)"
timeout 60 qvm-block list 2>&1 | head -60
echo; echo "### journal (non-kernel) since arming"
journalctl --since "$since" --no-pager -o short-iso _TRANSPORT=syslog + _TRANSPORT=journal + _TRANSPORT=stdout 2>/dev/null | grep -v -E 'sshd|pam_unix|session-[0-9]|Accepted publickey|systemd-logind|lab-virtio-sshd|u32job|qubesd.*(GET|POST)' | tail -n 100
echo; echo "### audit (journald audit transport) from arming until this observer started its own queries"
python3 /root/completion-20261212/EXP-U32/bin/u32-audit.py "$since" "$until"
echo; echo "### udev monitor (events per device)"
grep -E '^(UDEV|KERNEL)' "$D/udev-monitor.txt" | awk '{print $1, $3, $4}' | sort | uniq -c | head -80
echo; echo "### udev monitor, properties of interest"
grep -E '^(ID_FS_TYPE|ID_FS_LABEL|ID_FS_UUID|UDISKS_|SYSTEMD_READY|LVM_|MD_LEVEL|MD_STARTED|ID_PART_TABLE_TYPE|ID_BTRFS_READY)=' "$D/udev-monitor.txt" | sort | uniq -c | head -80
} > "$D/observe.txt" 2>&1
echo "wrote $D/observe.txt ($(wc -l < "$D/observe.txt") lines)"
