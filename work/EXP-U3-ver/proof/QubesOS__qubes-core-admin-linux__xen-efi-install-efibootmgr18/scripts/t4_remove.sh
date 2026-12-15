#!/bin/bash
. /root/t/t_common.sh
NEW=$(cat /root/t/NEWKVER); OLD=6.11.4-301.fc41.x86_64; E=/boot/efi/EFI/qubes
hdr "PHASE 4 remove: booted via xen.efi (000A), remove old kernel $OLD"
efi_lines
echo "== BEFORE (shipped plugin, called the way kernel-install calls it on removal)"
use_script shipped-90-xen-efi.install
cp $E/xen.cfg /root/r4.full
sh -x $P remove $OLD > /tmp/tr 2>&1; echo "exit=$?"; grep -m1 '^+ EFI_DIR=' /tmp/tr
grep -q "^\[$OLD\]" $E/xen.cfg && echo "RESULT: [$OLD] section still in xen.cfg" || echo "RESULT: [$OLD] removed"
ls $E | grep -q "vmlinuz-$OLD" && echo "RESULT: vmlinuz-$OLD + initramfs still on the ESP" || echo "RESULT: ESP files removed"
echo "== AFTER (patched plugin, real dnf remove)"
use_script fixed-90-xen-efi.install
dnf -y remove kernel-core-$OLD 2>&1 | grep -E 'Removing|Complete|rror' | grep -v posix
echo "dnf exit=${PIPESTATUS[0]}"
rpm -q kernel-core
esp_state
grep -q "^\[$OLD\]" $E/xen.cfg && echo "RESULT: [$OLD] section still in xen.cfg" || echo "RESULT: [$OLD] section removed"
ls $E | grep -q "vmlinuz-$OLD" && echo "RESULT: ESP files still there" || echo "RESULT: vmlinuz-$OLD and initramfs-$OLD.img removed from the ESP"
