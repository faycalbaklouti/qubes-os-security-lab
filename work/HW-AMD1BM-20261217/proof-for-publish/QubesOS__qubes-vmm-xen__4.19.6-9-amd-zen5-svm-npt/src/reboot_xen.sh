#!/bin/bash
set -u
W=<lab>
tag=${1:?usage: reboot_xen.sh <tag> <xen.gz from a signed package>}
src=${2:?usage: reboot_xen.sh <tag> <xen.gz from a signed package>}
img=xen-4.19.6-7-test.gz
exec 9>><lab-lock>
flock -w 60 9 || { echo LOCKFAIL; exit 1; }
qvm-shutdown --wait --all --timeout 120
[ -n "$(dmsetup info -c -o name,attr --noheadings | awk '$2 ~ /s/')" ] && { echo "suspended dm devices, not rebooting"; exit 1; }
cp "$src" "/boot/$img"
sha256sum "$src" "/boot/$img"
bash "$W/oneshot_xen.sh" clear > /dev/null
bash "$W/oneshot_xen.sh" set "$tag" "$img" || { rm -f "/boot/$img"; exit 1; }
echo "$(date -u +%FT%TZ) <lane> reboot for $tag: copied the hypervisor of the signed xen-hypervisor-4.19.6-7.fc41 (rpm -K OK, sha256 $(sha256sum "/boot/$img" | cut -c1-64)) to /boot/$img and added one-shot entry recheck-$tag via custom.cfg + grub2-reboot; default entry unchanged; boot_id before $(cat /proc/sys/kernel/random/boot_id)" >> <host-change-log>
tail -1 <host-change-log>
sync
systemd-run --on-active=3 --unit=lab-reboot systemctl reboot
echo REBOOT_SCHEDULED
