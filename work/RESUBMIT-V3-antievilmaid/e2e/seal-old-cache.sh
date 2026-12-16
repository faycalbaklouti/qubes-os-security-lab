#!/bin/bash
# Seal with a suffix cache that an older, unpatched initramfs on the AEM media would write for the label
# "aem/../../../lib" (the stick keeps its normal label "aem", so its uuid is still found).
set -u
mkdir -p /run/anti-evil-maid; printf '%s\n' '/../../../lib' > /run/anti-evil-maid/suffix
rm -f /var/lib/secret.fre
( sleep 40; S1=$(readlink -f /dev/disk/by-id/usb-QEMU_QEMU_HARDDISK_STICK1-0:0); [ -e "$S1" ] && echo 1 > /sys/block/${S1##*/}/device/delete ) &
echo "--- anti-evil-maid-seal (no argument, cached suffix: $(cat /run/anti-evil-maid/suffix))"
( cd /usr/sbin && timeout 90 anti-evil-maid-seal < /dev/null ); echo "rc=$?"
wait
echo "--- files written outside the AEM directory: $(ls -la /var/lib/secret.fre 2>&1)"
echo "--- mounts over /usr/lib: $(findmnt -rn -o TARGET,SOURCE /usr/lib || echo none)"
umount /usr/lib 2>/dev/null; rm -f /var/lib/secret.fre; rm -rf /run/anti-evil-maid
for h in /sys/class/scsi_host/host*/scan; do echo "- - -" > "$h"; done; sleep 5; udevadm settle
