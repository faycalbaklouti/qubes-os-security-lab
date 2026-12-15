#!/bin/bash
# r44-audit lab-only fixes in the R4.4 devel lab dom0 (not Qubes findings): hvc1 root getty, Xen console on com1, lab qrexec timeouts.
set -u
L=/root/completion-20261212/r44-audit; mkdir -p $L
exec > >(tee -a $L/labfix.log) 2>&1
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
systemctl enable serial-getty@hvc1.service lab-virtio-sshd.service 2>&1
systemctl is-enabled serial-getty@hvc1.service lab-virtio-sshd.service
sed -i 's/ com1=115200,8n1 console=none / com1=115200,8n1 /' /etc/default/grub
grep -E '^GRUB_CMDLINE_XEN_DEFAULT' /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1; echo "grub2-mkconfig rc=$?"
grep -m2 -E 'multiboot2 .*xen' /boot/grub2/grub.cfg | cut -c1-220
for q in sys-net sys-usb sys-firewall sys-whonix; do qvm-prefs $q qrexec_timeout 600; echo "$q qrexec_timeout=$(qvm-prefs $q qrexec_timeout) virt_mode=$(qvm-prefs $q virt_mode)"; done
echo LABFIX_DONE
