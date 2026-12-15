#!/bin/bash
. /root/t/t_common.sh
NEW=$(cat /root/t/NEWKVER)
hdr "PHASE 2 AFTER: patched 90-xen-efi.install, dnf reinstall kernel-core-$NEW (same kernel-install add path)"
echo "diff shipped -> patched:"; diff -u /root/t/shipped-90-xen-efi.install /root/t/fixed-90-xen-efi.install
use_script fixed-90-xen-efi.install
efi_lines
echo "+ dnf -y reinstall kernel-core-$NEW"
dnf -y reinstall kernel-core-$NEW 2>&1 | grep -E 'Reinstalling|Complete|Error|error' | grep -v posix
echo "dnf exit=${PIPESTATUS[0]}"
esp_state
grep -q "^\[$NEW\]" /boot/efi/EFI/qubes/xen.cfg && echo "RESULT: xen.cfg HAS [$NEW], $(grep ^default= /boot/efi/EFI/qubes/xen.cfg)" || echo "RESULT: xen.cfg does NOT have [$NEW]"
sh -x $P add "$NEW" /boot/efi/x /lib/modules/$NEW/vmlinuz 2>&1 | grep -E '^\+ EFI_DIR='
cmp /boot/vmlinuz-$NEW /boot/efi/EFI/qubes/vmlinuz-$NEW && echo "ESP vmlinuz-$NEW identical to /boot copy"
cmp /boot/initramfs-$NEW.img /boot/efi/EFI/qubes/initramfs-$NEW.img && echo "ESP initramfs-$NEW.img identical to /boot copy"
