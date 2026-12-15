#!/bin/bash
set -euo pipefail
OUT=/srv/lanes/EXP-U32-ver/tmp/cards/out
mkdir -p "$OUT"
cd /srv/lanes/EXP-U32-ver/tmp/cards

BOOT_UUID="6bdbdbac-cebf-46be-8c37-c4f356d1e0d8"
ROOT_UUID="31984903-52ee-4e3b-a130-3e42b1c13b1e"
LUKS_UUID="<redacted>"

gcc -static -Os -Wall -Wextra -Werror -o "$OUT/init-ver" init-ver.c

RULE=/run/udev/rules.d/00-exp-u32-ver-ignore.rules
mkdir -p /run/udev/rules.d
printf 'SUBSYSTEM=="block", ATTRS{loop/backing_file}=="%s/*", ENV{UDEV_DISABLE_PERSISTENT_STORAGE_RULES_FLAG}="1", ENV{DM_UDEV_DISABLE_OTHER_RULES_FLAG}="1"\n' "$OUT" > "$RULE"
udevadm control --reload

cleanup() {
  for l in $(losetup -a | grep -F "$OUT" | cut -d: -f1); do
    losetup -d "$l" 2>/dev/null || true
  done
  rm -f "$RULE"
  udevadm control --reload
}
trap cleanup EXIT

lvmconf() {
  echo "devices { use_devicesfile=0 filter=[\"a|^$1\$|\",\"r|.*|\"] } backup { backup=0 archive=0 } activation { udev_sync=0 udev_rules=0 }"
}

img=$OUT/ver-benign.img
rm -f "$img"; truncate -s 64M "$img"
printf 'label: dos\n,,c\n' | sfdisk -q "$img"
L=$(losetup -f --show -P "$img")
mkfs.vfat -n VERBENIGN "${L}p1" >/dev/null
losetup -d "$L"

img=$OUT/ver-c09.img
rm -f "$img"; truncate -s 256M "$img"
L=$(losetup -f --show "$img")
C=$(lvmconf "$L")
pvcreate --config "$C" -ff -y "$L"
vgcreate --config "$C" u32vervg "$L"
lvcreate --config "$C" -an -Zn -n root -L 128M u32vervg
lvcreate --config "$C" -an -Zn -n swap -L 32M u32vervg
ROOT_START=$(lvs --config "$C" --noheadings -o seg_pe_ranges u32vervg/root | sed 's/.*://; s/-.*//' | tr -d ' ')
SWAP_START=$(lvs --config "$C" --noheadings -o seg_pe_ranges u32vervg/swap | sed 's/.*://; s/-.*//' | tr -d ' ')
PE_START=$(pvs --config "$C" --noheadings --units b --nosuffix -o pe_start "$L" | tr -d ' ')
EXT=$(vgs --config "$C" --noheadings --units b --nosuffix -o vg_extent_size u32vervg | tr -d ' ')
vgrename --config "$C" u32vervg qubes_dom0
losetup -d "$L"

rm -f "$OUT/root.ext4"; truncate -s 128M "$OUT/root.ext4"
mkfs.ext4 -q -F -L u32verroot "$OUT/root.ext4"
for d in /sbin /etc /dev /proc /sys /run /usr /usr/lib /usr/lib/systemd; do
  debugfs -w -R "mkdir $d" "$OUT/root.ext4" >/dev/null 2>&1
done
debugfs -w -R "write $OUT/init-ver /sbin/init" "$OUT/root.ext4" >/dev/null 2>&1
debugfs -w -R "sif /sbin/init mode 0100755" "$OUT/root.ext4" >/dev/null 2>&1
printf 'NAME="U32VER card"\nID=u32ver\nVERSION_ID=1\n' > "$OUT/os-release"
debugfs -w -R "write $OUT/os-release /etc/os-release" "$OUT/root.ext4" >/dev/null 2>&1
dd if="$OUT/root.ext4" of="$img" bs=1M seek=$(( (PE_START + ROOT_START * EXT) / 1048576 )) conv=notrunc,sparse status=none

rm -f "$OUT/swap.img"; truncate -s 32M "$OUT/swap.img"; chmod 600 "$OUT/swap.img"
mkswap -L u32verswap "$OUT/swap.img" >/dev/null
dd if="$OUT/swap.img" of="$img" bs=1M seek=$(( (PE_START + SWAP_START * EXT) / 1048576 )) conv=notrunc,sparse status=none
rm -f "$OUT/root.ext4" "$OUT/swap.img" "$OUT/os-release"

img=$OUT/ver-md.img
rm -f "$img"; truncate -s 256M "$img"
L=$(losetup -f --show "$img")
mdadm --create /dev/md/u32vermd --run --force --homehost=u32ver --name=u32vermd --metadata=1.2 --level=1 --raid-devices=1 "$L"
mkfs.ext4 -q -F -L u32vermdfs /dev/md/u32vermd
mdadm --stop /dev/md/u32vermd
losetup -d "$L"

img=$OUT/ver-uuid-btrfs.img
rm -f "$img"; truncate -s 256M "$img"
printf 'label: dos\n,64M,83\n,64M,83\n,,83\n' | sfdisk -q "$img"
L=$(losetup -f --show -P "$img")
mkfs.ext4 -q -F -U "$BOOT_UUID" "${L}p1"
printf 'u32ver-pass' | cryptsetup luksFormat --batch-mode --type luks2 --uuid "$LUKS_UUID" --pbkdf pbkdf2 --pbkdf-force-iterations 1000 "${L}p2" -
mkfs.btrfs -q -f -L u32verbtrfs "${L}p3"
losetup -d "$L"

img=$OUT/ver-gpt32.img
rm -f "$img"; truncate -s 64M "$img"
args=(); for i in $(seq 1 32); do args+=(-n "$i:0:+1M" -c "$i:vpart$i"); done
sgdisk -q -o "${args[@]}" "$img"

for f in "$OUT"/ver-*.img; do
  gzip -f -k "$f"
done
cd "$OUT" && sha256sum ver-*.img init-ver && ls -lh ver-*.img.gz
