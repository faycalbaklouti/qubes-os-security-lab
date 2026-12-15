#!/bin/bash
set -u
LV=/dev/qubes_dom0/vm-openbsd-8-root
MNT=/root/completion-20261212/exp-u66-ver/mnt-root
echo "### read-only look at $LV (state committed after the last killed boot; the running qube uses the -snap volume)"
hostname; cat /proc/sys/kernel/random/boot_id; date -u
mkdir -p "$MNT"
LOOP=$(losetup -r -f --show -P "$LV") || exit 1
echo "loop=$LOOP"; lsblk -o NAME,SIZE "$LOOP"
modprobe ufs
mount -r -t ufs -o ufstype=ufs2 "${LOOP}p4" "$MNT" 2>&1; echo "mount rc=$?"
dmesg | tail -3
if mountpoint -q "$MNT"; then
  echo "--- /var/log/qubes listing"; ls -la --time-style=+%FT%T "$MNT/var/log/qubes" 2>&1 | head -40
  for f in supervise.log qubes-late.log qrexec-agent.log qubesdb.log; do echo "--- tail var/log/qubes/$f"; tail -20 "$MNT/var/log/qubes/$f" 2>&1; done
  echo "--- tail var/log/messages"; tail -40 "$MNT/var/log/messages" 2>&1
  echo "--- tail var/log/daemon"; tail -20 "$MNT/var/log/daemon" 2>&1
  echo "--- var/log/qubes-rw.log"; tail -10 "$MNT/var/log/qubes-rw.log" 2>&1
  echo "--- etc/ssh host keys"; ls -la --time-style=+%FT%T "$MNT/etc/ssh" 2>&1
  echo "--- var/run (left by a killed boot)"; ls -la --time-style=+%FT%T "$MNT/var/run" 2>&1 | head -30
  umount "$MNT"
fi
losetup -d "$LOOP"; rmdir "$MNT"
losetup -a | grep -c openbsd || true
echo "L2X-DONE"
