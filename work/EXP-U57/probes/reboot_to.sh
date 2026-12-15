#!/bin/bash
# usage: reboot_to.sh <id> "<extra Xen options>"   or   reboot_to.sh stock
set -eu
. /root/e2e/EXP-U57/u57lib.sh
running=$(xl list | awk 'NR>2 {print $1}' | tr '\n' ' ')
if [ "$1" = stock ]; then
    [ -e /boot/grub2/custom.cfg ] && bash "$D/oneshot.sh" clear
    grub2-editenv list
    echo "$(date -u +%FT%TZ) EXP-U57 REBOOT: back to the stock entry (saved_entry); qubes running before: $running" >> /root/e2e/SWAP.log
else
    bash "$D/oneshot.sh" set "$1" "$2"
    echo "$(date -u +%FT%TZ) EXP-U57 REBOOT: one-shot boot with Xen option '$2' (GRUB next_entry u57-$1, /boot/grub2/custom.cfg); the boot after it is stock again; host is not stock until the next EXP-U57 END line; qubes running before: $running" >> /root/e2e/SWAP.log
fi
sync
nohup systemctl reboot > /dev/null 2>&1 &
echo "reboot requested at $(date -u +%T), boot_id was $(cat /proc/sys/kernel/random/boot_id)"
