#!/bin/bash
# Inside the VM after a boot: what did the AEM units do in this boot?
set -u
printf '\n=== boot evidence  [%s]\n' "$(date -u +%H:%M:%S)"
cat /proc/cmdline
echo "stick1: $(lsblk -dnr -o NAME,LABEL,UUID /dev/disk/by-id/usb-QEMU_QEMU_HARDDISK_STICK1-0:0-part1)"
echo "--- AEM units in this boot (journal, includes the initrd part)"
journalctl -b --no-pager -o short-monotonic -u anti-evil-maid-unseal -u anti-evil-maid-check-mount-devs -u anti-evil-maid-seal 2>&1 | tail -40
echo "--- other AEM journal lines"
journalctl -b --no-pager -o short-monotonic 2>/dev/null | grep -E 'anti-evil-maid-(unseal|seal)\[|AEM' | tail -20
echo "--- /run/anti-evil-maid: $(ls -A /run/anti-evil-maid 2>&1 | tr '\n' ' ')"
echo "--- mounts of the stick or over /lib, /usr/lib:"
findmnt -rn -o TARGET,SOURCE | grep -E '/dev/sd|^/lib|^/usr/lib' || echo "(none)"
echo "--- the seal mount point for the label aem/../../../lib resolves to: $(readlink -f /mnt/anti-evil-maid/aem/../../../lib)"
echo "--- /usr/lib still the system's? $(ls /usr/lib | wc -l) entries, libc: $(ls /usr/lib64/libc.so.6 2>&1)"
echo "--- unexpected AEM files outside AEM dirs:"
ls -la /var/lib/secret.fre /lib/secret.fre.sealed2 /usr/lib/secret.fre.sealed2 2>&1 | grep -v 'No such' || echo "(none)"
echo "--- slot files: $(for f in /var/lib/anti-evil-maid/aem*/tpm-freshness-slot; do printf '%s=%s ' "$f" "$(cat "$f")"; done)"
systemctl is-system-running
