#!/bin/bash
# Host side: one arm of the upgrade test, on its own overlay of the disk saved after stage 3.
#   arm.sh official|patched
set -u
ARM=$1
W=/lab; B=$W/bin; L=$W/logs; VM=/vm/lab-upgrade/vm
step() { echo "ARM $ARM: $* $(date -u +%FT%TZ)"; }
run() {  # <log name> <max seconds> <script in /root/t> [arguments]
    local name=$1 max=$2; shift 2
    echo "bash /root/t/$*" > /tmp/lab-upgrade-$name.sh
    $B/d0bg.sh start lab-upgrade "$name" /tmp/lab-upgrade-$name.sh | tail -1
    $B/d0bg.sh wait lab-upgrade "$name" "$max" | tail -1
    rm -f /tmp/lab-upgrade-$name.sh
}
get() { timeout 900 $B/d0.py lab-upgrade 600 --get "$1" "$2" || echo "fetch of $1 failed"; }
echo "## where: host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) arm=$ARM"
[ -f $VM/lab-upgrade-after-stage3.qcow2 ] || { echo "ARM $ARM: NO_BASE"; exit 1; }
if [ -f $VM/qemu.pid ] && kill -0 "$(cat $VM/qemu.pid)" 2>/dev/null; then echo "ARM $ARM: LAB_RUNNING"; exit 1; fi
[ -e $VM/lab-upgrade-arm-$ARM.qcow2 ] && { echo "ARM $ARM: OVERLAY_EXISTS"; exit 1; }
sh /vm/scripts/lab-capacity.sh 15 || { echo "ARM $ARM: NO_CAPACITY"; exit 1; }
rm -f $VM/lab-upgrade.qcow2
qemu-img create -q -f qcow2 -b $VM/lab-upgrade-after-stage3.qcow2 -F qcow2 $VM/lab-upgrade.qcow2
step "the reboot after stage 3 (first R4.3 boot)"
$B/run-lab.sh lab-upgrade > $L/$ARM-boot1.txt 2>&1; rc=$?; echo "boot rc=$rc: $(tail -1 $L/$ARM-boot1.txt)"
[ $rc = 0 ] || { echo "ARM $ARM: FAILED at the first boot"; exit 1; }
step "stages 4 to 6"
run $ARM-s456 9000 stage456.sh $ARM
get /root/t/run/s4.clean $L/lab-upgrade-$ARM-s4-upgrade-output.txt
get /root/t/run/s56.clean $L/lab-upgrade-$ARM-s56-upgrade-output.txt
step "reboot of the upgraded system"
$B/reboot-lab.sh lab-upgrade > $L/$ARM-boot2.txt 2>&1; rc=$?; echo "boot rc=$rc: $(tail -1 $L/$ARM-boot2.txt)"
[ $rc = 0 ] || { echo "ARM $ARM: FAILED at the reboot"; exit 1; }
run $ARM-after-reboot 1800 after-reboot.sh
step "normal use"
run $ARM-normal-use 5400 normal-use.sh
step "a qube writes a second volume group named qubes_dom0"
run $ARM-collision 5400 collision.sh
if [ "$ARM" = official ]; then
    step "this change on top of the official upgrade"
    run $ARM-limit 2700 limit.sh
else
    step "stage 5 cases"
    run $ARM-finalize-cases 7200 finalize-cases.sh
fi
step "power off"
P=$(cat $VM/qemu.pid)
echo 'sync; systemctl poweroff' | timeout 40 $B/d0.py lab-upgrade 20 - >/dev/null 2>&1 || true
t0=$(date +%s)
while kill -0 "$P" 2>/dev/null && [ $(( $(date +%s) - t0 )) -lt 900 ]; do sleep 5; done
if kill -0 "$P" 2>/dev/null; then echo "ARM $ARM: STILL_RUNNING after 900 s"; exit 1; fi
mv $VM/lab-upgrade.qcow2 $VM/lab-upgrade-arm-$ARM.qcow2
ls -la $VM/*.qcow2 | cut -c1-140
echo "ARM $ARM: DONE $(date -u +%FT%TZ)"
