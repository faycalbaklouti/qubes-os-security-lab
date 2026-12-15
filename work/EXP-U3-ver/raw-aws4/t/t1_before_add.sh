#!/bin/bash
. /root/t/t_common.sh
hdr "PHASE 1 BEFORE: shipped 90-xen-efi.install, dnf installs a newer dom0 kernel (booted via xen.efi)"
rpm -q efibootmgr efivar-libs systemd-udev dracut kernel-core
echo "shipped rpm file sha256: $(sha256sum /root/rpms/usr/lib/kernel/install.d/90-xen-efi.install | cut -d' ' -f1)"
echo "github main f2120f69f8 sha256: $(sha256sum /root/t/main-kernel-xen-efi.install | cut -d' ' -f1)"
use_script shipped-90-xen-efi.install
efi_lines
esp_state
echo "+ dnf -y install kernel (newer, from fedora-updates)"
dnf -y install kernel 2>&1 | grep -vE '^\s*$|Downloading|MiB/s|KiB/s' | tail -25
echo "dnf exit=${PIPESTATUS[0]}"
NEW=$(rpm -q --last kernel-core | head -1 | sed 's/^kernel-core-//; s/ .*//')
echo "newest kernel-core: $NEW ; /boot: $(ls /boot | grep -c "$NEW") files"
esp_state
grep -q "^\[$NEW\]" /boot/efi/EFI/qubes/xen.cfg && echo "RESULT: xen.cfg HAS [$NEW]" || echo "RESULT: xen.cfg does NOT have [$NEW] (default still $(grep ^default= /boot/efi/EFI/qubes/xen.cfg))"
echo "+ trace of the plugin as kernel-install calls it:"
sh -x $P add "$NEW" "/boot/efi/x" "/lib/modules/$NEW/vmlinuz" 2>&1 | sed -n '1,8p'
echo "exit=$?"
grep -q "^\[$NEW\]" /boot/efi/EFI/qubes/xen.cfg && echo "RESULT: xen.cfg HAS [$NEW]" || echo "RESULT: xen.cfg still does NOT have [$NEW]"
echo "$NEW" > /root/t/NEWKVER
