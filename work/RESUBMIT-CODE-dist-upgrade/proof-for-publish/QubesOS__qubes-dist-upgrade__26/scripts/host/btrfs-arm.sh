#!/bin/bash
# Host side: one arm of the upgrade test without LVM in dom0, on its own overlay of the disk saved after stage 3.
#   LAB=<lab name> btrfs-arm.sh official|patched
set -u
ARM=$1; LAB=${LAB:?lab name}
BASE=/vm/lab-btrfs/vm/lab-btrfs-after-stage3.qcow2
. /lab/bin/lab-step.sh
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) arm=$ARM lab=$LAB"
[ -f $BASE ] || { echo "ARM $ARM: NO_BASE"; exit 1; }
mkdir -p $VM
if [ -f $VM/qemu.pid ] && kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null; then echo "ARM $ARM: LAB_RUNNING"; exit 1; fi
[ -e $VM/arm-$ARM.qcow2 ] && { echo "ARM $ARM: OVERLAY_EXISTS"; exit 1; }
ok=0
for try in $(seq 1 90); do
    if cap=$(sh /vm/scripts/lab-capacity.sh 15); then ok=1; echo "$cap"; break; fi
    [ $((try % 10)) = 1 ] && echo "waiting for capacity, check $try: $cap $(date -u +%T)"
    sleep 40
done
[ $ok = 1 ] || { echo "ARM $ARM: NO_CAPACITY"; exit 3; }
rm -f $VM/$LAB.qcow2
qemu-img create -q -f qcow2 -b $BASE -F qcow2 $VM/$LAB.qcow2
step "arm $ARM: the reboot after stage 3 (first R4.3 boot)"
$B/run-lab.sh $LAB > $L/btrfs-$ARM-boot1.txt 2>&1; rc=$?; echo "boot rc=$rc: $(tail -1 $L/btrfs-$ARM-boot1.txt)"
[ $rc = 0 ] || { echo "ARM $ARM: FAILED at the first boot"; exit 1; }
step "arm $ARM: stages 4 to 6"
run $ARM-s456 9000 stage456.sh $ARM
get /root/t/run/s4.clean $L/$LAB-$ARM-s4-upgrade-output.txt
get /root/t/run/s56.clean $L/$LAB-$ARM-s56-upgrade-output.txt
step "arm $ARM: reboot of the upgraded system"
$B/reboot-lab.sh $LAB > $L/btrfs-$ARM-boot2.txt 2>&1; rc=$?; echo "boot rc=$rc: $(tail -1 $L/btrfs-$ARM-boot2.txt)"
[ $rc = 0 ] || { echo "ARM $ARM: FAILED at the reboot"; exit 1; }
run $ARM-after-reboot 1800 after-reboot.sh
step "arm $ARM: normal use"
run $ARM-normal-use 5400 normal-use.sh
if [ "$ARM" = patched ]; then
    step "arm $ARM: stage 5 cases"
    run $ARM-btrfs-cases 5400 btrfs-cases.sh
fi
step "arm $ARM: power off"
poweroff_lab || exit 1
mv $VM/$LAB.qcow2 $VM/arm-$ARM.qcow2
echo "ARM $ARM: DONE $(date -u +%FT%TZ)"
