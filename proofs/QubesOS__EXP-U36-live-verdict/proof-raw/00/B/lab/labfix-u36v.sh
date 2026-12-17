#!/bin/bash
# R44-LAB-EXP-U36 lab-only settings in the u36v dom0 (not Qubes findings); appends to /root/e2e/u36v-lab/labfix.log.
set -u
D=/root/e2e/u36v-lab
mkdir -p $D
exec >> $D/labfix.log 2>&1
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
systemctl enable serial-getty@hvc1.service lab-virtio-sshd.service
systemctl is-enabled serial-getty@hvc1.service lab-virtio-sshd.service sshd.service
if grep -q -E '^GRUB_CMDLINE_XEN_DEFAULT=.* console=none' /etc/default/grub; then
    sed -i '/^GRUB_CMDLINE_XEN_DEFAULT=/s/ console=none//g' /etc/default/grub
    grub2-mkconfig -o /boot/grub2/grub.cfg > /dev/null 2>&1
    echo "grub2-mkconfig rc=$?"
fi
grep -E '^GRUB_CMDLINE' /etc/default/grub
for q in sys-net sys-firewall sys-whonix; do
    qvm-prefs $q qrexec_timeout 600
    echo "$q qrexec_timeout=$(qvm-prefs $q qrexec_timeout) virt_mode=$(qvm-prefs $q virt_mode)"
done
qubes-prefs default_qrexec_timeout 600
echo "default_qrexec_timeout=$(qubes-prefs default_qrexec_timeout)"
if [ -z "$(qubes-prefs default_dispvm)" ]; then
    qubes-prefs default_dispvm default-dvm
fi
for p in default_dispvm clockvm updatevm default_netvm default_template; do
    echo "qubes-prefs $p: $(qubes-prefs $p)"
done
echo LABFIX_DONE
