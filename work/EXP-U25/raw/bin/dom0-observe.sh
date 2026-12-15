echo "## where: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ) tag=${TAG:-none}"
echo "## running qubes: $(qvm-ls --running --raw-list 2>/dev/null | paste -sd' ')"
echo "## losetup"
losetup --list --output NAME,BACK-FILE,RO,DIO,PARTSCAN 2>&1
echo "## devices file: $(ls /etc/lvm/devices/system.devices 2>/dev/null || echo absent)"
for dev in $(losetup --list --noheadings --output NAME 2>/dev/null) $(ls /dev/mapper/ 2>/dev/null | grep -E '@crypt|crypt@|vm-volatile' | sed 's|^|/dev/mapper/|'); do
  bf=$(losetup --list --noheadings --output BACK-FILE "$dev" 2>/dev/null)
  case "$bf" in */vm-kernels/*) continue;; esac
  echo "-- $dev ${bf}"
  udevadm info -q property -n "$dev" 2>&1 | grep -E '^(ID_FS_|DM_UDEV_DISABLE|UDEV_DISABLE_PERSISTENT|QUBES_|UDISKS_|SYSTEMD_READY|DM_NAME|DM_UUID|ID_PART)' | paste -sd' '
  echo "   first bytes seen by dom0: $(dd if="$dev" bs=512 skip=1 count=1 status=none 2>/dev/null | head -c 8 | od -An -c | tr -s ' ') | md@4K: $(dd if="$dev" bs=4096 skip=1 count=1 status=none 2>/dev/null | head -c 4 | od -An -tx1 | tr -s ' ') | btrfs@64K+64: $(dd if="$dev" bs=65536 skip=1 count=1 status=none 2>/dev/null | head -c 72 | tail -c 8)"
done
echo "## lsblk -f (loops and dm only)"
lsblk -f -o NAME,FSTYPE,LABEL,UUID 2>&1 | grep -E 'loop|crypt|volatile|NAME' | grep -v 'vm-kernels'
echo "## pvs --nohints"
pvs --nohints -o pv_name,vg_name,pv_uuid 2>&1
echo "## vgs --nohints"
vgs --nohints -o vg_name,vg_uuid,pv_count,lv_count 2>&1
echo "## lvs (activation state of any guest LV)"
lvs --nohints -o vg_name,lv_name,lv_active 2>&1 | grep -v -E ' vm-|pool|root|swap' | head
echo "## btrfs filesystem show"
btrfs filesystem show 2>&1
echo "## /proc/mdstat"; cat /proc/mdstat
echo "## kernel btrfs registered devices (sysfs)"
for f in /sys/fs/btrfs/*/devices/*; do [ -e "$f" ] && echo "$f -> $(readlink -f "$f")"; done 2>/dev/null | head
echo "## lvm online state"
ls /run/lvm/pvs_online /run/lvm/vgs_online 2>&1 | head
echo "## journal since ${SINCE:-boot}: btrfs, md, lvm, loop"
if [ -n "${SINCE:-}" ]; then J="--since=$SINCE"; else J="-b"; fi
journalctl $J --no-pager -o short-iso 2>/dev/null | grep -iE 'btrfs|md/raid|mdadm|md[0-9]+:|pvscan|lvm|duplicate|u25|qubes_dom0|vgchange' | grep -v -E 'audit:|AVC' | tail -40
