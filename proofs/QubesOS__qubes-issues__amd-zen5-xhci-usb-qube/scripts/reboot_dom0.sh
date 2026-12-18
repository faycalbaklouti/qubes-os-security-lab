#!/bin/bash
set -u
W=<lab>
tag=${1:?usage: reboot_dom0.sh <tag> "<extra dom0 kernel options>"}
opts=${2:?usage: reboot_dom0.sh <tag> "<extra dom0 kernel options>"}
exec 9>><lab-lock>
flock -w 60 9 || { echo LOCKFAIL; exit 1; }
k=$(uname -r)
grep -q '^CONFIG_USB_XHCI_PCI=m' "/boot/config-$k" || { echo "xhci_pci is not a module, stop"; exit 1; }
qvm-shutdown --wait --all --timeout 120
[ -n "$(dmsetup info -c -o name,attr --noheadings | awk '$2 ~ /s/')" ] && { echo "suspended dm devices, not rebooting"; exit 1; }
bash "$W/oneshot_dom0.sh" clear > /dev/null
bash "$W/oneshot_dom0.sh" set "$tag" "$opts" || exit 1
echo "$(date -u +%FT%TZ) <lane> reboot for $tag: one-shot entry recheck-$tag with dom0 kernel option '$opts' via custom.cfg + grub2-reboot (keeps every xHCI controller away from a dom0 driver for that boot); default entry unchanged; boot_id before $(cat /proc/sys/kernel/random/boot_id)" >> <host-change-log>
tail -1 <host-change-log>
sync
systemd-run --on-active=3 --unit=lab-reboot systemctl reboot
echo REBOOT_SCHEDULED
