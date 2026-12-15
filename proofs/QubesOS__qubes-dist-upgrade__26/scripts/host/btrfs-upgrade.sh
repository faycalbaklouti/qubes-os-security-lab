#!/bin/bash
# Host side: preparation and stages 1 to 3 in the Btrfs lab; its disk is then kept as the base of both arms,
# which run side by side when the host has room for a second lab and one after the other when it has not.
set -u
LAB=lab-btrfs
. /lab/bin/lab-step.sh
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
step "preparation"
run prep 3600 prep-btrfs-r42.sh
grep -q 'PREP DONE' $L/$LAB-prep.txt || { echo "$LAB: FAILED at the preparation"; exit 1; }
grep -q 'HTTP status 200' $L/$LAB-prep.txt || { echo "$LAB: FAILED no network from sys-firewall"; exit 1; }
step "stages 1 to 3"
run s123 10800 stage123.sh
get /root/t/run/s123.clean $L/$LAB-s123-upgrade-output.txt
grep -q 'stages 1-3 exit status: 0' $L/$LAB-s123.txt || { echo "$LAB: FAILED in stages 1 to 3"; exit 1; }
step "power off at the reboot point"
poweroff_lab || exit 1
[ -e $VM/$LAB-after-stage3.qcow2 ] && { echo "$LAB: BASE_EXISTS"; exit 1; }
mv $VM/$LAB.qcow2 $VM/$LAB-after-stage3.qcow2 && chmod a-w $VM/$LAB-after-stage3.qcow2
qemu-img info $VM/$LAB-after-stage3.qcow2 | grep -E 'virtual size|disk size'
echo "$LAB: BASE SAVED $(date -u +%FT%TZ)"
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
echo "$LAB: ALL DONE $(date -u +%FT%TZ)"
