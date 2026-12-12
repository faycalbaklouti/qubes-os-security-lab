#!/bin/bash
# Make the LUKS root arguments permanent in /etc/default/grub and /etc/kernel/cmdline, the way a
# Qubes dom0 install has them, so grub2-mkconfig (run by anti-evil-maid-install) keeps them.
set -eu
R=$(grep -o 'root=UUID=[^ ]*' /proc/cmdline); L=$(grep -o 'rd.luks.uuid=[^ ]*' /proc/cmdline)
A="no_timer_check console=tty1 console=ttyS0,115200n8 systemd.firstboot=off $R $L enforcing=0"
sed -i "s|^GRUB_CMDLINE_LINUX_DEFAULT=.*|GRUB_CMDLINE_LINUX_DEFAULT=\"$A\"|" /etc/default/grub
echo "$A" > /etc/kernel/cmdline
grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1
grubby --update-kernel=ALL --remove-args="rootflags"
grubby --update-kernel=ALL --args="$R $L enforcing=0"
