#!/bin/bash
set -euo pipefail
LAB=u49
DIR=/srv/e2e/$LAB; VM=$DIR/vm
sh /srv/e2e/scripts/lab-capacity.sh 14
mkdir -p "$VM" "$DIR/bin" "$DIR/logs"
[ -f "$VM/$LAB.qcow2" ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 "$VM/$LAB.qcow2"
[ -f "$VM/zdisk.qcow2" ] || qemu-img create -q -f qcow2 "$VM/zdisk.qcow2" 24G
date -u +%FT%TZ
hostname; cat /proc/sys/kernel/random/boot_id; echo "ksm_run=$(cat /sys/kernel/mm/ksm/run)"
LAB_SMP=4 LAB_MEM=12288 /srv/e2e/scripts/boot-lab.sh $LAB
date -u +%FT%TZ
echo BOOT_SCRIPT_DONE rc=$?
