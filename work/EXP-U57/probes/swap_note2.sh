#!/bin/bash
LINE="$(date -u +%FT%TZ) EXP-U57 NOTE: from the reboot at 04:14:13 to 04:18:45 UTC, EXP-U57 didn't hold /root/e2e/LOCK: its lock helper read a pid file left from the previous boot and took it for its own lock. Only its own qube starts ran in that window, with no dom0, GRUB, HWP or package change; it took the LOCK again at 04:18:45 for the final stock arm."
flock -w 20 /root/e2e/LOCK bash -c 'printf "%s\n" "$1" >> /root/e2e/SWAP.log' _ "$LINE"
rc=$?
if [ "$rc" -eq 0 ]; then
  echo "APPENDED host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
  tail -1 /root/e2e/SWAP.log
else
  echo "NOT_APPENDED flock_rc=$rc"
fi
