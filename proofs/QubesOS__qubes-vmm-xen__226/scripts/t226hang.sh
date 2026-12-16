#!/bin/bash
set -u
D=/root/test
L=$D/log226; mkdir -p $L
ARM=$1
exec > >(tee -a $L/run-$ARM-qvm-start.log) 2>&1
echo "== $(date -u +%FT%TZ) arm=$ARM qvm-start after the trigger, dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), $(rpm -q xen-hypervisor)"
qvm-create --template fedora-44-xfce --label red --property netvm= --property memory=450 --property maxmem=700 test-qube2
timeout 120 qvm-start test-qube2
echo "qvm-start exit=$? (124 = still not started after 120 s)"
xl list 2>&1 | head -5 &
sleep 10; echo "xl list after 10 s: $(jobs -r | wc -l) still running"
echo "== done $(date -u +%FT%TZ)"
