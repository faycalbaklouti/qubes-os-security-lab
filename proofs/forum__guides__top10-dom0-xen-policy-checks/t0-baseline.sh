#!/bin/bash
# forum-guides baseline facts (private lab lab1 on <lab-host>, nested Qubes OS 4.3.2, KSM on at L0)
set -u
echo "## boot_id $(cat /proc/sys/kernel/random/boot_id) host $(hostname) date $(date -u +%FT%TZ)"
uname -r
xl info | grep -E '^(xen_version|xen_extra|xen_commandline)'
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-admin-client xen-hvm-stubdom-linux xen-hvm-stubdom-linux-full \
  qubes-mgmt-salt-dom0-virtual-machines qubes-mgmt-salt-dom0-qvm qubes-mgmt-salt grub2-tools dnf5 dnf 2>&1
echo '## qvm-ls'; qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE,NETVM,TEMPLATE
echo '## /etc/default/grub'; cat /etc/default/grub
echo '## /proc/cmdline'; cat /proc/cmdline
echo '## grub.cfg kernel lines'; grep -nE '^[[:space:]]*(module2|linux|multiboot2)[[:space:]]' /boot/grub2/grub.cfg | head -6
ls -la /boot/efi/EFI/qubes/ 2>&1 | head -8
echo '## lspci -k usb/vga'; lspci -k | grep -A3 -iE 'usb|vga'
echo '## qvm-pci'; qvm-pci
echo '## repos'; ls /etc/yum.repos.d/
grep -H -E '^\[|^enabled|^gpgcheck' /etc/yum.repos.d/*.repo | grep -iE 'rpmfusion|^.*:\[' | head -40
echo '## dnf.conf'; cat /etc/dnf/dnf.conf
echo '## qemu-extra-args in xen.xml'; grep -n 'qemu-extra-args' /usr/share/qubes/templates/libvirt/xen.xml
echo '## stubdom rootfs'; ls -la /usr/libexec/xen/boot/; file /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs
rpm -qf /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs; echo "config files of that package:"; rpm -qc $(rpm -qf /usr/libexec/xen/boot/qemu-stubdom-linux-rootfs)
echo '## qubes-vm@'; systemctl cat qubes-vm@.service
echo '## swap/mem'; swapon --show; free -m
echo '## lightdm autologin'; grep -nE '^[[:space:]]*#?[[:space:]]*autologin-user' /etc/lightdm/lightdm.conf
echo '## default-mgmt-dvm'; qvm-prefs default-mgmt-dvm netvm 2>&1; qvm-prefs default-mgmt-dvm template 2>&1
