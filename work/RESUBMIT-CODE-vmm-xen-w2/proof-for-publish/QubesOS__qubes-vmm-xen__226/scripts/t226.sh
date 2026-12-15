#!/bin/bash
set -u
D=/root/test
L=$D/log226; mkdir -p $L
ARM=$1; MODE=$2
exec > >(tee -a $L/run-$ARM-$MODE.log) 2>&1
echo "== $(date -u +%FT%TZ) arm=$ARM mode=$MODE dom0 boot_id $(cat /proc/sys/kernel/random/boot_id) $(uname -r) (nested lab, KSM on at L0)"
echo "-- $(rpm -q xen-hypervisor); /boot/xen-4.19.6.gz sha256 $(sha256sum /boot/xen-4.19.6.gz | cut -c1-16); rpm -V xen-hypervisor: $(rpm -V xen-hypervisor >/dev/null 2>&1 && echo clean || echo changed)"
xl info | grep -E '^(xen_version|xen_extra|xen_changeset|cc_compile_date|build_id)'
xl dmesg | grep -E 'Xen version|build-id' | head -2
O=$L/probe-$ARM-$MODE.out
setsid timeout 900 $D/domctl-probe $MODE > $O 2>&1 < /dev/null
echo "probe exit=$?"
cat $O
echo "xl dmesg tail:"; xl dmesg | tail -4
echo "== done $(date -u +%FT%TZ)"
