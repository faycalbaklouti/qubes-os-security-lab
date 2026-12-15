#!/bin/bash
set -e
D0=/srv/e2e/u55v/d0
$D0 'mkdir -p /root/completion-20261212/EXP-U55-ver && cp -an /etc/default/grub /root/completion-20261212/EXP-U55-ver/grub.default.orig && sed -i "s|^GRUB_CMDLINE_XEN_DEFAULT=.*|GRUB_CMDLINE_XEN_DEFAULT=\"console=vga,com1 com1=115200,8n1 noreboot dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096\"|" /etc/default/grub && grep -n GRUB_CMDLINE_XEN_DEFAULT /etc/default/grub && grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1 && grep -m2 -n "multiboot2 .*xen" /boot/grub2/grub.cfg'
nohup /srv/e2e/scripts/unlock-lab.sh u55v > /srv/e2e/u55v/logs/unlock1.log 2>&1 < /dev/null &
sleep 2
$D0 'nohup sh -c "qvm-shutdown --all --wait --timeout 300; systemctl reboot" > /root/completion-20261212/EXP-U55-ver/reboot1.log 2>&1 < /dev/null &' || true
echo REBOOT_REQUESTED $(date -u +%FT%TZ)
