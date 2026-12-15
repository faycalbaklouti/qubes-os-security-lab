#!/bin/bash
# Host side: boot a throwaway overlay of the patched arm's disk, run the follow-up captures, remove the overlay.
set -u
LAB=lab-upgrade
. /lab/bin/lab-step.sh
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
[ -f $VM/lab-upgrade-arm-patched.qcow2 ] || { echo "FOLLOW-UP: NO_DISK"; exit 1; }
if [ -f $VM/qemu.pid ] && kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null; then echo "FOLLOW-UP: LAB_RUNNING"; exit 1; fi
[ -e $VM/lab-upgrade.qcow2 ] && { echo "FOLLOW-UP: DISK_EXISTS"; exit 1; }
sh /vm/scripts/lab-capacity.sh 15 || { echo "FOLLOW-UP: NO_CAPACITY"; exit 1; }
qemu-img create -q -f qcow2 -b $VM/lab-upgrade-arm-patched.qcow2 -F qcow2 $VM/lab-upgrade.qcow2
$B/run-lab.sh lab-upgrade > $L/patched-boot3.txt 2>&1; rc=$?; echo "boot rc=$rc: $(tail -1 $L/patched-boot3.txt)"
[ $rc = 0 ] || { echo "FOLLOW-UP: FAILED at the boot"; exit 1; }
$B/d0bg.sh start lab-upgrade patched-follow-up $W/dom0/follow-up.sh | tail -1
$B/d0bg.sh wait lab-upgrade patched-follow-up 3600 | tail -1
poweroff_lab || exit 1
rm -f $VM/lab-upgrade.qcow2
echo "FOLLOW-UP: DONE $(date -u +%FT%TZ)"
