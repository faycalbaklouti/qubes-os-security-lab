#!/bin/bash
set -uo pipefail
B=/srv/e2e/xcsver
M=$B/mnt
NBD=/dev/nbd7
if mountpoint -q "$M"; then
  ls -la "$M/etc/systemd/system/multi-user.target.wants/" | grep -E 'lab-'
  ls -la "$M/etc/systemd/system/initial-setup.service" "$M/usr/local/sbin/lab-agent.py" "$M/etc/systemd/system/lab-agent.service"
  ls "$M/etc/ssh/" | grep -c host_ || true
  ls -la "$M/root/xcs" "$M/root/xcs/rpms"
  cat "$M/proc/cmdline" 2>/dev/null | head -1
  grep -E 'selinux|security=' "$M/etc/default/grub" || echo "no selinux= in grub defaults"
  sync
  umount "$M"
fi
vgchange -an --devices /dev/mapper/xcsver-luks qubes_dom0 2>&1
cryptsetup close xcsver-luks 2>&1
qemu-nbd --disconnect $NBD
echo "nbd7 size now $(cat /sys/block/nbd7/size)"
ls /dev/mapper/
echo CLEAN_DONE
