#!/bin/bash
# Finding 2: build the patched dracut hooks, a diff in anaconda source layout, and an initrd that
# is the official one plus the two patched hook files (appended cpio; later archives win).
set -eu
L=/srv/qubes-lab/runs/EXP-U9
I=$L/iso/x/initrd
P=$L/f2
rm -rf "$P"; mkdir -p "$P/a/dracut" "$P/b/dracut" "$P/ov/usr/lib/dracut/hooks/pre-trigger"
cp "$I/usr/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh" "$P/a/dracut/kickstart-genrules.sh"
cp "$I/usr/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh" "$P/a/dracut/driver-updates-genrules.sh"
cp "$P"/a/dracut/*.sh "$P/b/dracut/"
python3 - "$P/b/dracut" <<'PY'
import sys,re
d=sys.argv[1]
p=d+'/kickstart-genrules.sh'; s=open(p).read()
old='''    "")
        if [ -z "$kickstart" ] && [ -z "$(getarg inst.ks=)" ]; then
            when_diskdev_appears "$(disk_to_dev_path LABEL=OEMDRV)" \\
                fetch-kickstart-disk "\\$env{DEVNAME}" "/ks.cfg"
            wait_for_disks
        fi
    ;;
'''
assert old in s; s=s.replace(old,''); open(p,'w').write(s)
p=d+'/driver-updates-genrules.sh'; s=open(p).read()
old='''DD_OEMDRV=""
if [ -f /tmp/dd_interactive ]; then
    initqueue --onetime --settled --name zz_dd_interactive \\
        systemctl start "driver-updates@$(find_tty).service"
else
    # Only process OEMDRV in non-interactive mode
    DD_OEMDRV="LABEL=OEMDRV"
fi
'''
new='''if [ -f /tmp/dd_interactive ]; then
    initqueue --onetime --settled --name zz_dd_interactive \\
        systemctl start "driver-updates@$(find_tty).service"
fi
'''
assert old in s; s=s.replace(old,new)
old='''# Run driver-updates for LABEL=OEMDRV and any other requested disk/image
for dd in $DD_OEMDRV $DD_DISKS; do'''
new='''# Run driver-updates for any requested disk/image
for dd in $DD_DISKS; do'''
assert old in s; s=s.replace(old,new); open(p,'w').write(s)
PY
cd "$P"
diff -u a/dracut/kickstart-genrules.sh b/dracut/kickstart-genrules.sh > hooks.diff || true
diff -u a/dracut/driver-updates-genrules.sh b/dracut/driver-updates-genrules.sh >> hooks.diff || true
sed -i -E 's/^(--- a\/[^\t]+)\t.*/\1/; s/^(\+\+\+ b\/[^\t]+)\t.*/\1/' hooks.diff
cat hooks.diff
sh -n b/dracut/kickstart-genrules.sh && bash -n b/dracut/driver-updates-genrules.sh && echo "syntax ok"
install -m 755 b/dracut/kickstart-genrules.sh ov/usr/lib/dracut/hooks/pre-trigger/50-kickstart-genrules.sh
install -m 755 b/dracut/driver-updates-genrules.sh ov/usr/lib/dracut/hooks/pre-trigger/55-driver-updates-genrules.sh
(cd ov && find . | cpio -o -H newc --quiet | gzip -9 > ../overlay.cpio.gz)
cat "$L/iso/x/initrd.img" overlay.cpio.gz > "$L/iso/x/initrd-patched.img"
sha256sum "$L/iso/x/initrd.img" "$L/iso/x/initrd-patched.img" overlay.cpio.gz
