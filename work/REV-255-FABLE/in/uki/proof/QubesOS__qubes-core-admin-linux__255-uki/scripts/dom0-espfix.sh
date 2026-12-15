#!/bin/bash
# espfix.sh: put the unified image that mkuki.sh placed in /boot on the ESP, and point the UKI entries that
# 25_unified_xen_linux generated at it (only their search and chainloader lines change). Xen's EFI loader needs a
# firmware-readable filesystem on the device it was loaded from; /boot is ext4, the ESP is FAT.
set -eu
E=/mnt/esp; D=/dev/disk/by-id/scsi-0QEMU_QEMU_HARDDISK_r255esp-part1
mkdir -p $E; mountpoint -q $E || mount $D $E
mkdir -p $E/EFI/qubes
rm -f $E/EFI/qubes/uki-xen-signed-*.efi
U=$(ls /boot/uki-xen-signed-*.efi)
cp "$U" $E/EFI/qubes/; sync
ESPUUID=$(blkid -s UUID -o value $D); BOOTUUID=$(blkid -s UUID -o value /dev/sda2)
python3 - "$ESPUUID" "$BOOTUUID" <<'PY'
import re, sys
esp, boot = sys.argv[1], sys.argv[2]
p = "/boot/grub2/grub.cfg"
s = open(p).read()
out, inuki, n = [], False, 0
for line in s.splitlines(True):
    if re.match(r"\s*menuentry .*'uki-xen-", line):
        inuki = True
    if inuki:
        if "--set=root" in line and boot in line:
            line = line.replace(boot, esp); n += 1
        line = re.sub(r"(chainloader\s+)/uki-xen-signed-", r"\1/EFI/qubes/uki-xen-signed-", line)
        line = line.replace("insmod ext2", "insmod fat")
        if re.match(r"\s*}\s*$", line):
            inuki = False
    out.append(line)
open(p, "w").write("".join(out))
print("UKI entries pointed at the ESP: %d search lines" % n)
PY
grep -n -E "chainloader" /boot/grub2/grub.cfg | cut -c1-120
sha256sum "$U" $E/EFI/qubes/$(basename "$U")
