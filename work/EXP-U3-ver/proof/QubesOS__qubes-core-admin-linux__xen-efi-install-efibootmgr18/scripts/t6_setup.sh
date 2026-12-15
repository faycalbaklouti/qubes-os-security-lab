#!/bin/bash
. /root/t/t_common.sh
for b in $(efibootmgr | sed -n "s/^Boot\(....\)\* Qubes custom dir.*/\1/p"); do efibootmgr -q -b $b -B; done
hdr "PHASE 6 setup: second direct-xen.efi entry in a custom ESP directory with R4.0-doc load options"
NEW=$(cat /root/t/NEWKVER); OLD=6.11.4-301.fc41.x86_64
C=/boot/efi/EFI/QubesOS
mkdir -p $C
cp /boot/efi/EFI/qubes/xen.efi /boot/efi/EFI/qubes/vmlinuz-$NEW /boot/efi/EFI/qubes/initramfs-$NEW.img $C/
sed "/^\[$OLD\]/,/^ramdisk=/d" /boot/efi/EFI/qubes/xen.cfg > $C/xen.cfg
esp_state $C
efibootmgr -q -c -d /dev/sdb -p 1 -L "Qubes custom dir" -l '\EFI\QubesOS\xen.efi' -u "placeholder /mapbs /noexitboot"
N=$(efibootmgr | sed -n 's/^Boot\(....\)\* Qubes custom dir.*/\1/p')
efibootmgr -q -o $(efibootmgr | sed -n 's/^BootOrder: //p' | sed "s/,$N//; s/^$N,//") 
efibootmgr -q -n $N
efibootmgr -v | grep -E -A2 "^(BootNext|BootOrder|Boot$N)"
