#!/bin/bash
# EXP-U32: build the SD card images used in the lab (raw, 256 MiB each; QEMU needs a power-of-two size).
# Run as root on a build host. Every LVM/md command is limited to this script's own loop device.
# Inputs (environment): ROOT_UUID BOOT_UUID LUKS_UUID ROOT_LABEL BOOT_LABEL (dom0's values, read from the lab).
set -euo pipefail
OUT=${OUT:-/srv/lanes/EXP-U32/cards/out}
SIZE=256M
mkdir -p "$OUT"
cd "$(dirname "$0")"
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "dom0 values: ROOT_UUID=$ROOT_UUID BOOT_UUID=$BOOT_UUID LUKS_UUID=<redacted> ROOT_LABEL=${ROOT_LABEL:-} BOOT_LABEL=${BOOT_LABEL:-}"

gcc -static -Os -Wall -Wextra -Werror -o "$OUT/init-u32" init.c

# Keep this build host's own udev from probing, activating or assembling the card images.
RULE=/run/udev/rules.d/00-exp-u32-ignore-card-images.rules
mkdir -p /run/udev/rules.d
printf 'SUBSYSTEM=="block", ATTRS{loop/backing_file}=="%s/*", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1", ENV{DM_UDEV_DISABLE_OTHER_RULES_FLAG}="1"\n' "$OUT" > "$RULE"
udevadm control --reload
cleanup() { for l in $(losetup -j "$OUT" 2>/dev/null | cut -d: -f1; losetup -a | grep -F "$OUT" | cut -d: -f1); do losetup -d "$l" 2>/dev/null || true; done; rm -f "$RULE"; udevadm control --reload; }
trap cleanup EXIT

attach() { losetup -f --show -P "$1"; }
lvmconf() { echo "devices { use_devicesfile=0 filter=[\"a|^$1\$|\",\"r|.*|\"] } backup { backup=0 archive=0 } activation { udev_sync=0 udev_rules=0 }"; }

# c01: GPT with 120 small partitions (kernel partition parser, udev event fan-out)
img=$OUT/c01-gpt-120-partitions.img; rm -f "$img"; truncate -s $SIZE "$img"
args=(); for i in $(seq 1 120); do args+=(-n "$i:0:+1M" -c "$i:u32part$i"); done
sgdisk -q -o "${args[@]}" "$img"

# c02: MBR, p1 ext4 cloning dom0's /boot UUID+label, p2 ext4 cloning dom0's root UUID+label
img=$OUT/c02-ext4-dom0-uuid-clones.img; rm -f "$img"; truncate -s $SIZE "$img"
printf 'label: dos\n,100M,83\n,,83\n' | sfdisk -q "$img"
L=$(attach "$img")
mkfs.ext4 -q -F -U "$BOOT_UUID" ${BOOT_LABEL:+-L "$BOOT_LABEL"} "${L}p1"
mkfs.ext4 -q -F -U "$ROOT_UUID" ${ROOT_LABEL:+-L "$ROOT_LABEL"} "${L}p2"
losetup -d "$L"

# c03: MBR, p1 vfat, p2 exfat, p3 btrfs (plain removable-media file systems)
img=$OUT/c03-vfat-exfat-btrfs.img; rm -f "$img"; truncate -s $SIZE "$img"
printf 'label: dos\n,64M,c\n,64M,7\n,,83\n' | sfdisk -q "$img"
L=$(attach "$img")
mkfs.vfat -n U32VFAT "${L}p1" >/dev/null
mkfs.exfat -L U32EXFAT "${L}p2" >/dev/null
mkfs.btrfs -q -f -L u32btrfs "${L}p3"
losetup -d "$L"

# c04: whole-card LVM PV, VG qubes_dom0 with LVs root (ext4 + benign diagnostic init) and swap
img=$OUT/c04-lvm-vg-qubes_dom0.img; rm -f "$img"; truncate -s $SIZE "$img"
L=$(attach "$img"); C=$(lvmconf "$L")
pvcreate --config "$C" -ff -y "$L"
vgcreate --config "$C" u32buildvg "$L"
lvcreate --config "$C" -an -Zn -n root -L 128M u32buildvg
lvcreate --config "$C" -an -Zn -n swap -L 32M u32buildvg
read -r ROOT_START < <(lvs --config "$C" --noheadings --units b --nosuffix -o seg_pe_ranges u32buildvg/root | sed 's/.*://; s/-.*//')
PE_START=$(pvs --config "$C" --noheadings --units b --nosuffix -o pe_start "$L" | tr -d ' ')
EXT=$(vgs --config "$C" --noheadings --units b --nosuffix -o vg_extent_size u32buildvg | tr -d ' ')
read -r SWAP_START < <(lvs --config "$C" --noheadings --units b --nosuffix -o seg_pe_ranges u32buildvg/swap | sed 's/.*://; s/-.*//')
vgrename --config "$C" u32buildvg qubes_dom0
vgs --config "$C" -o vg_name,vg_uuid,pv_count,lv_count,vg_attr qubes_dom0
lvs --config "$C" -o lv_name,lv_size,seg_pe_ranges qubes_dom0
losetup -d "$L"
rm -f "$OUT/root.ext4"; truncate -s 128M "$OUT/root.ext4"
mkfs.ext4 -q -F -L u32cardroot "$OUT/root.ext4"
debugfs -w -R "mkdir /sbin" "$OUT/root.ext4"
for d in /etc /dev /proc /sys /run /usr /usr/lib /usr/lib/systemd; do debugfs -w -R "mkdir $d" "$OUT/root.ext4"; done
debugfs -w -R "write $OUT/init-u32 /sbin/init" "$OUT/root.ext4"
debugfs -w -R "sif /sbin/init mode 0100755" "$OUT/root.ext4"
debugfs -w -R "symlink /usr/lib/systemd/systemd /sbin/init" "$OUT/root.ext4"
printf 'NAME="U32 test card"\nID=u32card\nVERSION_ID=1\n' > "$OUT/os-release"
debugfs -w -R "write $OUT/os-release /etc/os-release" "$OUT/root.ext4"
dd if="$OUT/root.ext4" of="$img" bs=1M seek=$(( (PE_START + ROOT_START * EXT) / 1048576 )) conv=notrunc,sparse status=none
rm -f "$OUT/swap.img"; truncate -s 32M "$OUT/swap.img"; mkswap -L u32cardswap "$OUT/swap.img" >/dev/null
dd if="$OUT/swap.img" of="$img" bs=1M seek=$(( (PE_START + SWAP_START * EXT) / 1048576 )) conv=notrunc,sparse status=none
rm -f "$OUT/root.ext4" "$OUT/swap.img" "$OUT/os-release"
echo "c04 root LV at byte $(( PE_START + ROOT_START * EXT )), swap LV at byte $(( PE_START + SWAP_START * EXT ))"

# c05: whole-card LVM PV with an unrelated VG (u32cardvg/data, ext4), to test event autoactivation
img=$OUT/c05-lvm-vg-other.img; rm -f "$img"; truncate -s $SIZE "$img"
L=$(attach "$img"); C=$(lvmconf "$L")
pvcreate --config "$C" -ff -y "$L"
vgcreate --config "$C" u32cardvg "$L"
lvcreate --config "$C" -an -Zn -n data -L 64M u32cardvg
losetup -d "$L"

# c06: md RAID1 (metadata 1.2) with one member and ext4 inside, to test incremental assembly
img=$OUT/c06-md-raid1.img; rm -f "$img"; truncate -s $SIZE "$img"
L=$(attach "$img")
mdadm --create /dev/md/u32card --run --force --homehost=u32card --name=u32card --metadata=1.2 --level=1 --raid-devices=1 "$L"
mkfs.ext4 -q -F -L u32mdfs /dev/md/u32card
mdadm --detail /dev/md/u32card | grep -E 'UUID|Name|Raid Level|State :'
mdadm --stop /dev/md/u32card
losetup -d "$L"

# c07: LUKS2 header carrying dom0's own LUKS UUID (rd.luks.uuid), empty payload
img=$OUT/c07-luks-dom0-uuid.img; rm -f "$img"; truncate -s $SIZE "$img"
printf 'u32-card-passphrase' | cryptsetup luksFormat --batch-mode --type luks2 --uuid "$LUKS_UUID" --pbkdf pbkdf2 --pbkdf-force-iterations 1000 "$img" -
cryptsetup luksDump "$img" | grep -E '^(Version|UUID)'

# c08: LUKS2 header with its own UUID (ordinary encrypted card)
img=$OUT/c08-luks-other.img; rm -f "$img"; truncate -s $SIZE "$img"
printf 'u32-card-passphrase' | cryptsetup luksFormat --batch-mode --type luks2 --pbkdf pbkdf2 --pbkdf-force-iterations 1000 "$img" -
cryptsetup luksDump "$img" | grep -E '^(Version|UUID)'

echo "leftover dm/md/loop state on this host (must be empty):"
dmsetup ls | grep -E 'u32|qubes_dom0' || true
grep -E 'u32' /proc/mdstat || true
losetup -a | grep -F "$OUT" || true
cd "$OUT" && sha256sum c0*.img init-u32
