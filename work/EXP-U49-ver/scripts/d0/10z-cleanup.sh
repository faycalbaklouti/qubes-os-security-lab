#!/bin/bash
echo "### 10z-cleanup $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
pkill -f /home/user/steps.sh; pkill -f /root/exp-u49-ver/run/10-issue-repro.sh; sleep 2
zpool list -H -o name | grep -qx evil && zpool export evil
qvm-check -q test-vm 2>/dev/null && { qvm-kill test-vm 2>/dev/null; qvm-remove -f test-vm; }
rm -f /tmp/pool.img /home/user/steps.sh
rmdir /mnt/build 2>/dev/null
findmnt /usr/local/bin || echo "/usr/local/bin: not a mount point"
zpool list -H -o name; qvm-check test-vm 2>&1; ls -la /tmp/pool.img 2>&1
