#!/bin/bash
set -u
W=<lab>
tag=${1:?tag}
img=xen-4.19.6-7-test.gz
exec 9>><lab-lock>
flock -w 60 9 || { echo LOCKFAIL; exit 1; }
bash "$W/oneshot_xen.sh" clear > /dev/null
rm -f "/boot/$img"
ls /boot/grub2/custom.cfg "/boot/$img" 2>&1
echo "$(date -u +%FT%TZ) <lane> $tag booted (boot_id $(cat /proc/sys/kernel/random/boot_id), hypervisor $(xl dmesg | grep -m1 'Xen version' | cut -c1-120)); custom.cfg and /boot/$img removed right after boot, so the next reboot is stock" >> <host-change-log>
xl info | grep -E '^(xen_commandline|build_id)'
xl dmesg | grep -m1 'Xen version'
bash "$W/gfnb_run.sh" "$tag-shipped-4.19.6-7"
cat "$W/gfnb/out/$tag-shipped-4.19.6-7/meta.txt"
sha256sum -c "$W/boot-files-before.sha256"
