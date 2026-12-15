#!/bin/sh
set -eu
L=u56x
cap=$(sh /srv/e2e/scripts/lab-capacity.sh 12 | tail -1)
echo "$cap"
case "$cap" in "CAPACITY OK"*) ;; *) echo "BOOT-ABORTED no capacity"; exit 3 ;; esac
mkdir -p /srv/e2e/$L/vm
[ -f /srv/e2e/$L/vm/$L.qcow2 ] || qemu-img create -f qcow2 -b /srv/e2e/base/base-r44dev-20261214.qcow2 -F qcow2 /srv/e2e/$L/vm/$L.qcow2
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) ksm_run $(cat /sys/kernel/mm/ksm/run) start $(date -u +%FT%TZ)"
LAB_SMP=4 LAB_MEM=12288 BOOT_TIMEOUT=2400 /srv/e2e/scripts/boot-lab-r44dev.sh $L
echo "BOOT-SCRIPT-END $(date -u +%FT%TZ)"
