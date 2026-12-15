#!/bin/bash
# Rebuild the overlay with only the two hook files (no directory entries, owner root) and rerun.
set -eu
L=/srv/qubes-lab/runs/EXP-U9
P=$L/f2
pkill -f "name exp-u9-oemdrv-patched" || true
cd "$P/ov"
printf '%s\n' usr/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh usr/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh | cpio -o -H newc -R 0:0 --quiet | gzip -9 > ../overlay.cpio.gz
gzip -dc ../overlay.cpio.gz | cpio -tv --quiet
cat "$L/iso/x/initrd.img" ../overlay.cpio.gz > "$L/iso/x/initrd-patched.img"
sha256sum "$L/iso/x/initrd.img" "$L/iso/x/initrd-patched.img" ../overlay.cpio.gz | tee "$P/initrd.sha256"
sleep 2
bash "$L/oemdrv-go2.sh"
