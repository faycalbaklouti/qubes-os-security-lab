#!/bin/bash
# REV-1047-BEN, R4.4 lab overlay only: add dom0=pvh to the Xen command line of every GRUB entry and reboot dom0.
# The overlay is a throwaway copy of the kept image; the PV grub.cfg is kept as grub.cfg.pv-r47.
set -eu
CFG=/boot/grub2/grub.cfg
[ -f $CFG.pv-r47 ] || cp -p $CFG $CFG.pv-r47
sed -i 's#\(multiboot2[[:space:]]\+/xen[^[:space:]]*[[:space:]]\+placeholder\)\([[:space:]]\)#\1 dom0=pvh\2#' $CFG
grep -n 'multiboot2' $CFG
diff $CFG.pv-r47 $CFG || true
echo "$(date -u +%FT%TZ) PVH switch: dom0=pvh added, rebooting (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/r47/SWAP.log
sync
systemctl reboot
