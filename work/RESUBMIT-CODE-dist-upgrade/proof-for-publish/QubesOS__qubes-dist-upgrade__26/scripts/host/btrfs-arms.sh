#!/bin/bash
# Host side: both arms of the Btrfs test from the disk saved after stage 3, side by side when the host has room.
set -u
LAB=lab-btrfs
. /lab/bin/lab-step.sh
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
df -h --output=avail,pcent /srv | tail -1 | sed 's/^/host disk free: /'
LAB=lab-btrfs bash $B/btrfs-arm.sh official > $L/btrfs-arm-official.txt 2>&1 &
off=$!
sleep 20
LAB=lab-btrfs bash $B/btrfs-arm.sh patched > $L/btrfs-arm-patched.txt 2>&1; rcp=$?
wait $off; echo "$LAB: arm official rc=$? $(tail -1 $L/btrfs-arm-official.txt)"
if [ $rcp = 3 ]; then
    echo "$LAB: no room for the second lab earlier, running the patched arm now"
    LAB=lab-btrfs bash $B/btrfs-arm.sh patched > $L/btrfs-arm-patched.txt 2>&1; rcp=$?
fi
echo "$LAB: arm patched rc=$rcp $(tail -1 $L/btrfs-arm-patched.txt)"
echo "$LAB: ARMS DONE $(date -u +%FT%TZ)"
