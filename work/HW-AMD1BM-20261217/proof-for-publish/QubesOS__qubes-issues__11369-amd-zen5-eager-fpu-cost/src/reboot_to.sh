#!/bin/bash
set -u
D=<lab>/recheck
tag=${1:?usage: reboot_to.sh <tag> stock|"<extra Xen options>"}
opts=${2:?usage: reboot_to.sh <tag> stock|"<extra Xen options>"}
exec 9>><lab-lock>
flock -w 60 9 || { echo LOCKFAIL; exit 1; }
qvm-shutdown --wait --all --timeout 120
xl list
[ -n "$(dmsetup info -c -o name,attr --noheadings | awk '$2 ~ /s/')" ] && { echo "suspended dm devices, not rebooting"; exit 1; }
bash "$D/oneshot.sh" clear > /dev/null
if [ "$opts" != stock ]; then
    bash "$D/oneshot.sh" set "$tag" "$opts" || exit 1
fi
grub2-editenv list
echo "$(date -u +%FT%TZ) <lane> reboot for $tag: $([ "$opts" = stock ] && echo 'stock entry, no custom.cfg' || echo "one-shot entry recheck-$tag with '$opts' via custom.cfg + grub2-reboot; default entry unchanged"); boot_id before $(cat /proc/sys/kernel/random/boot_id)" >> <host-change-log>
tail -1 <host-change-log>
sync
systemd-run --on-active=3 --unit=lab-reboot systemctl reboot
echo REBOOT_SCHEDULED
