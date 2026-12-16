#!/bin/bash
# Host side: power the lab off at the reboot point after stage 3 and keep that disk as the read-only base of every arm.
set -u
W=/lab; B=$W/bin; VM=/vm/lab-upgrade/vm
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
[ -e $VM/lab-upgrade-after-stage3.qcow2 ] && { echo BASE_EXISTS; exit 1; }
P=$(cat $VM/qemu.pid)
echo 'sync; systemctl poweroff' | timeout 40 $B/d0.py lab-upgrade 20 - >/dev/null 2>&1 || true
t0=$(date +%s)
while kill -0 "$P" 2>/dev/null && [ $(( $(date +%s) - t0 )) -lt 900 ]; do sleep 5; done
if kill -0 "$P" 2>/dev/null; then echo "STILL_RUNNING after 900 s"; exit 1; fi
echo "the lab powered off after $(( $(date +%s) - t0 )) s"
mv $VM/lab-upgrade.qcow2 $VM/lab-upgrade-after-stage3.qcow2 && chmod a-w $VM/lab-upgrade-after-stage3.qcow2
qemu-img check $VM/lab-upgrade-after-stage3.qcow2 2>&1 | tail -2
qemu-img info $VM/lab-upgrade-after-stage3.qcow2 | grep -E 'virtual size|disk size'
echo BASE_SAVED $(date -u +%FT%TZ)
