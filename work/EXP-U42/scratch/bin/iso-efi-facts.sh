#!/bin/bash
# EXP-U42: the ISO's UEFI boot path: El Torito catalog, /EFI/BOOT files with hashes, grub.cfg, boot-related packages
set -u
W=/srv/qubes-lab/runs/EXP-U42
I=$W/iso/Qubes-R4.3.2-x86_64.iso
X=$W/iso/x
rm -rf $X; mkdir -p $X
echo "## host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
echo "### El Torito boot catalog"
xorriso -indev $I -report_el_torito plain 2>/dev/null
echo "### /EFI tree"
xorriso -indev $I -find /EFI -exec lsdl 2>/dev/null
echo "### /images tree"
xorriso -indev $I -find /images -exec lsdl 2>/dev/null
xorriso -osirrox on -indev $I -extract /EFI $X/EFI -extract /images/efiboot.img $X/efiboot.img \
  -extract /images/pxeboot $X/pxeboot >/dev/null 2>&1
chmod -R u+w $X
echo "### hashes"
find $X -type f -exec sha256sum {} + | sed "s|$X/||" | sort -k2
echo "### /EFI/BOOT/grub.cfg (verbatim)"
cat $X/EFI/BOOT/grub.cfg
echo "### efiboot.img contents"
mdir -/ -i $X/efiboot.img ::/ 2>/dev/null || echo "(mtools not available)"
echo "### boot-related packages on the ISO"
xorriso -indev $I -find /Packages -type f 2>/dev/null | grep -E "/(kernel|kernel-latest|grub2|shim|efibootmgr|efivar|xen|xen-hypervisor|qubes-vmm-xen|qubes-core-dom0-linux|dracut|lvm2|sbsigntools|pesign|qubes-pecheck|fwupd|anaconda|qubes-anaconda|mokutil)[-.]" | sed 's|.*/||' | sort
echo "### file type of BOOTX64.EFI and grubx64.efi"
file $X/EFI/BOOT/*.EFI $X/EFI/BOOT/*.efi 2>/dev/null
for f in $X/EFI/BOOT/*.EFI $X/EFI/BOOT/*.efi; do [ -f "$f" ] || continue; echo "--- sbverify --list $(basename $f)"; sbverify --list "$f" 2>&1 | head -20; done
echo ISOFACTS_DONE
