#!/bin/bash
# EXP-U32: build c09, the "card left in at boot" card: whole-card LVM PV, VG qubes_dom0 with LVs root
# (ext4 holding the diagnostic /sbin/init from init-boot.c) and swap. Same layout as c04, newer init.
set -euo pipefail
OUT=${OUT:-/srv/lanes/EXP-U32/cards/out}
cd "$(dirname "$0")"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
gcc -static -Os -Wall -Wextra -Werror -o "$OUT/init-boot" init-boot.c
RULE=/run/udev/rules.d/00-exp-u32-ignore-card-images.rules
mkdir -p /run/udev/rules.d
printf 'SUBSYSTEM=="block", ATTRS{loop/backing_file}=="%s/*", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1", ENV{DM_UDEV_DISABLE_OTHER_RULES_FLAG}="1"\n' "$OUT" > "$RULE"
udevadm control --reload
cleanup() { for l in $(losetup -a | grep -F "$OUT" | cut -d: -f1); do losetup -d "$l" 2>/dev/null || true; done; rm -f "$RULE"; udevadm control --reload; }
trap cleanup EXIT
img=$OUT/c09-lvm-qubes_dom0-bootinit.img; rm -f "$img"; truncate -s 256M "$img"
L=$(losetup -f --show "$img")
C="devices { use_devicesfile=0 filter=[\"a|^$L\$|\",\"r|.*|\"] } backup { backup=0 archive=0 } activation { udev_sync=0 udev_rules=0 }"
pvcreate --config "$C" -ff -y "$L"
vgcreate --config "$C" u32buildvg "$L"
lvcreate --config "$C" -an -Zn -n root -L 128M u32buildvg
lvcreate --config "$C" -an -Zn -n swap -L 32M u32buildvg
ROOT_START=$(lvs --config "$C" --noheadings -o seg_pe_ranges u32buildvg/root | sed 's/.*://; s/-.*//' | tr -d ' ')
SWAP_START=$(lvs --config "$C" --noheadings -o seg_pe_ranges u32buildvg/swap | sed 's/.*://; s/-.*//' | tr -d ' ')
PE_START=$(pvs --config "$C" --noheadings --units b --nosuffix -o pe_start "$L" | tr -d ' ')
EXT=$(vgs --config "$C" --noheadings --units b --nosuffix -o vg_extent_size u32buildvg | tr -d ' ')
vgrename --config "$C" u32buildvg qubes_dom0
vgs --config "$C" -o vg_name,vg_uuid,pv_count,lv_count,vg_attr qubes_dom0
lvs --config "$C" -o lv_name,lv_size,seg_pe_ranges qubes_dom0
losetup -d "$L"
rm -f "$OUT/root.ext4"; truncate -s 128M "$OUT/root.ext4"
mkfs.ext4 -q -F -L u32cardroot "$OUT/root.ext4"
for d in /sbin /etc /dev /proc /sys /run /usr /usr/lib /usr/lib/systemd; do debugfs -w -R "mkdir $d" "$OUT/root.ext4"; done
debugfs -w -R "write $OUT/init-boot /sbin/init" "$OUT/root.ext4"
debugfs -w -R "sif /sbin/init mode 0100755" "$OUT/root.ext4"
printf 'NAME="U32 test card"\nID=u32card\nVERSION_ID=1\n' > "$OUT/os-release"
debugfs -w -R "write $OUT/os-release /etc/os-release" "$OUT/root.ext4"
dd if="$OUT/root.ext4" of="$img" bs=1M seek=$(( (PE_START + ROOT_START * EXT) / 1048576 )) conv=notrunc,sparse status=none
rm -f "$OUT/swap.img"; truncate -s 32M "$OUT/swap.img"; chmod 600 "$OUT/swap.img"; mkswap -L u32cardswap "$OUT/swap.img" >/dev/null
dd if="$OUT/swap.img" of="$img" bs=1M seek=$(( (PE_START + SWAP_START * EXT) / 1048576 )) conv=notrunc,sparse status=none
rm -f "$OUT/root.ext4" "$OUT/swap.img" "$OUT/os-release"
echo "c09 root LV at byte $(( PE_START + ROOT_START * EXT )), swap LV at byte $(( PE_START + SWAP_START * EXT ))"
echo "leftover dm/loop state on this host (must be empty):"
dmsetup ls | grep -E 'u32|qubes_dom0' || true
losetup -a | grep -F "$OUT" || true
cd "$OUT" && sha256sum c09-lvm-qubes_dom0-bootinit.img init-boot
