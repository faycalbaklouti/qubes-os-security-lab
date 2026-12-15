#!/bin/bash
set -euo pipefail
LAB=u65; DIR=/srv/e2e/$LAB; VM=$DIR/vm
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
sh /srv/e2e/scripts/lab-capacity.sh 16
mkdir -p $VM
[ -f $VM/$LAB.qcow2 ] || qemu-img create -q -f qcow2 -b /srv/e2e/base/base-20261212.qcow2 -F qcow2 $VM/$LAB.qcow2
ls -la $VM
LAB_SMP=8 LAB_MEM=16384 BOOT_TIMEOUT=1200 /srv/e2e/scripts/boot-lab.sh $LAB
echo "BOOT_SCRIPT_DONE rc=$? $(date -u +%FT%TZ)"
