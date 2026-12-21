#!/bin/bash
# XL-003: one full lab cycle on aws: boot the lab, run run-boot.sh in its dom0, copy the logs into
# the lane dir, power the lab off. usage: run-lab.sh RUNTAG
set -u
L=/srv/e2e/XL-003
SSH="ssh -F $L/vm/mux/ssh_config"
tag=$1
sh /srv/qubes-lab/tracker/ops/tools/lab-capacity.sh 16 | tee /dev/stderr | grep -q 'CAPACITY OK' || exit 1
bash "$L/scripts/boot-lab.sh" || exit 1
for i in $(seq 30); do
    timeout 60 $SSH dom0 'echo ssh-ok $(cat /proc/sys/kernel/random/boot_id)' && break
    sleep 5
done
$SSH dom0 "rm -rf /root/xl003/logs; bash /root/xl003/run-boot.sh $tag"
bash "$L/scripts/fetch-logs.sh" "$tag"
timeout 60 $SSH dom0 'systemctl poweroff'
for i in $(seq 60); do
    [ -f "$L/vm/qemu.pid" ] || { echo "QEMU_GONE after $((i * 5)) s"; exit 0; }
    sleep 5
done
echo "QEMU_STILL_RUNNING"
exit 1
