#!/bin/bash
set -euo pipefail
D=/root/test
L=$D/log226; mkdir -p $L
ARM=$1
exec > >(tee -a $L/run-$ARM-lifecycle.log) 2>&1
echo "== $(date -u +%FT%TZ) arm=$ARM qube lifecycle, dom0 boot_id $(cat /proc/sys/kernel/random/boot_id), $(rpm -q xen-hypervisor), running build_id $(xl info | awk '/^build_id/{print $3}')"
qvm-create --template fedora-44-xfce --label red --property netvm= --property memory=450 --property maxmem=700 --property qrexec_timeout=600 test-qube
time qvm-start test-qube
xl list | awk '{print $1, $2, $3, $4}'
timeout 300 qvm-run -p test-qube 'uname -r && cat /sys/hypervisor/version/extra' < /dev/null
qvm-shutdown --wait --timeout 300 test-qube
qvm-remove -f test-qube
echo "lifecycle: OK"
echo "== done $(date -u +%FT%TZ)"
