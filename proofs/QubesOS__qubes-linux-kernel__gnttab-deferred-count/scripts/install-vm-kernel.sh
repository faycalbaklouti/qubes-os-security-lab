#!/bin/bash
# dom0 (testhost): add one set of VM kernel packages (modules, devel,
# qubes-vm) under /root/e2e/LOCK and log it in SWAP.log.
# usage: install-vm-kernel.sh DIR VERSION DESCRIPTION
set -u
LANE=gnttab-test
DIR=$1 VER=$2 DESC=$3
BID=$(cat /proc/sys/kernel/random/boot_id)
KSM=$(cat /sys/kernel/mm/ksm/run)
cd "$DIR" || exit 1
exec 9>/root/e2e/LOCK
flock -w 600 9 || { echo LOCK_TIMEOUT; exit 1; }
echo "$(date -u +%FT%TZ) $LANE START: adding VM kernel packages kernel-latest-{modules,devel,qubes-vm}-$VER ($DESC) for throwaway qubes gnttab-test-*; no installed package is replaced and default_kernel stays $(qubes-prefs default_kernel), holding LOCK (boot_id $BID, KSM run=$KSM)" >> /root/e2e/SWAP.log
rpm -ivh --oldpackage "kernel-latest-modules-$VER.x86_64.rpm" "kernel-latest-devel-$VER.x86_64.rpm" "kernel-latest-qubes-vm-$VER.x86_64.rpm" 2>&1 | tail -n 6
RC=${PIPESTATUS[0]}
echo "rpm rc=$RC"
echo "$(date -u +%FT%TZ) $LANE SWAP installed kernel-latest-modules-$VER.x86_64 kernel-latest-devel-$VER.x86_64 kernel-latest-qubes-vm-$VER.x86_64 (rpm rc=$RC, boot_id $BID)" >> /root/e2e/SWAP.log
echo "$(date -u +%FT%TZ) $LANE NOTE: LOCK released; the added packages stay installed (additive only, not the default kernel) until this lane removes them at its end" >> /root/e2e/SWAP.log
qubes-prefs default_kernel
ls /var/lib/qubes/vm-kernels/
