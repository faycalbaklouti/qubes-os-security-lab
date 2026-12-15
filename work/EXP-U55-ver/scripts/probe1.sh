#!/bin/bash
D0=/srv/e2e/u55v/d0
$D0 'grep -n -E "GRUB_CMDLINE_XEN|GRUB_CMDLINE_LINUX" /etc/default/grub; ls -la /boot/efi/EFI/qubes/ 2>/dev/null | head; ls /boot/grub2/grub.cfg /boot/efi/EFI/qubes/grub.cfg 2>&1; [ -d /sys/firmware/efi ] && echo EFI_BOOT || echo BIOS_BOOT; ls /usr/lib/xen/bin/ /usr/libexec/xen/bin/ 2>/dev/null; ls /usr/libexec/xen/boot/ 2>/dev/null; xl list; qvm-prefs sys-usb | grep -E "^(vcpus|memory|maxmem|virt_mode|kernel |template)"'
$D0 'qvm-run --pass-io -u root sys-usb "lspci -nn; lspci -vv -s \$(lspci -n | awk \"/1033:0194/ {print \\\$1}\") 2>/dev/null | grep -E \"MSI|Region|Vector|PBA|Kernel driver\"; nproc; uname -r; cat /proc/cmdline; ls /sys/bus/pci/drivers/xhci_hcd/"' 2>&1
