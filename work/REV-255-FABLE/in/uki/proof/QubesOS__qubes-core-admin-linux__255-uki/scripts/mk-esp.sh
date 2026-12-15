#!/bin/bash
# writable ESP for the r255 lab: GPT disk with one EFI System partition holding a FAT32 volume of exactly the
# partition's size (made as a separate file with mkfs.vfat -C, filled with mtools, written into place), signed
# GRUB EFI from grub2-efi-x64-2.06-8.fc41 as \EFI\BOOT\BOOTX64.EFI and \EFI\qubes\grubx64.efi, plus the stub grub.cfg
set -eux
W=/srv/qubes-lab/runs/REV-255-UKI; VM=/srv/e2e/r255/vm; I=$VM/esp.img; F=$VM/esp-part.img
G=$W/build/grubefi/boot/efi/EFI/qubes/grubx64.efi
rm -f $I $F; truncate -s 1G $I
sgdisk -n1:2048:0 -t1:ef00 -c1:"EFI System" $I
START=2048; END=$(( $(stat -c %s $I) / 512 - 34 ))
sgdisk -i 1 $I 2>&1 | grep -E 'sector' || true
SECTORS=$((END - START + 1))
mkfs.vfat -F 32 -n ESP -i 25520255 -C $F $((SECTORS / 2))
mmd -i $F ::/EFI ::/EFI/BOOT ::/EFI/qubes
mcopy -i $F $G ::/EFI/BOOT/BOOTX64.EFI
mcopy -i $F $G ::/EFI/qubes/grubx64.efi
mcopy -i $F /srv/e2e/r255/esp/EFI/qubes/grub.cfg ::/EFI/qubes/grub.cfg
mcopy -i $F /srv/e2e/r255/esp/EFI/qubes/grub.cfg ::/EFI/BOOT/grub.cfg
dd if=$F of=$I bs=512 seek=$START conv=notrunc status=none
rm -f $F
sgdisk -p $I | tail -3
mdir -i $I@@$((START * 512)) -/ ::/EFI | tail -6
