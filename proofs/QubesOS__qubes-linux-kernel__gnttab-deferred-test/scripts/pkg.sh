#!/bin/bash
# dom0: add or remove VM kernel packages for the throwaway qubes under
# /root/test-lock, logged in SWAP.log. Additive only: no installed package is
# replaced and default_kernel is not changed.
# usage: pkg.sh add DIR | pkg.sh remove NVR...
set -u
LANE=gnttab-test
BID=$(cat /proc/sys/kernel/random/boot_id)
KSM=$(cat /sys/kernel/mm/ksm/run)
exec 9>/root/test-lock
flock -w 5400 9 || { echo LOCK_TIMEOUT; exit 1; }
echo "lock taken $(date -u +%FT%TZ)"
case "$1" in
add)
    cd "$2"
    echo "$(date -u +%FT%TZ) $LANE SWAP START: adding VM kernel packages $(ls *.rpm | tr '\n' ' ')for throwaway qubes gnttab-test-*; no installed package is replaced and default_kernel stays $(qubes-prefs default_kernel), holding LOCK (boot_id $BID, KSM run=$KSM)" >> /root/test-host-changes.log
    rpm -ivh --oldpackage *.rpm 2>&1 | tail -6
    RC=${PIPESTATUS[0]}
    echo "$(date -u +%FT%TZ) $LANE SWAP END: rpm -i rc=$RC, LOCK released; the added packages stay installed until this lane removes them (boot_id $BID)" >> /root/test-host-changes.log
    ;;
remove)
    shift
    echo "$(date -u +%FT%TZ) $LANE SWAP START: removing the VM kernel packages this lane added: $*, holding LOCK (boot_id $BID, KSM run=$KSM)" >> /root/test-host-changes.log
    rpm -e "$@" 2>&1 | tail -6
    RC=${PIPESTATUS[0]}
    echo "$(date -u +%FT%TZ) $LANE SWAP END: rpm -e rc=$RC, vm-kernels now $(ls /var/lib/qubes/vm-kernels | tr '\n' ' ')default_kernel $(qubes-prefs default_kernel), LOCK released (boot_id $BID)" >> /root/test-host-changes.log
    ;;
esac
echo "rc=$RC"
ls /var/lib/qubes/vm-kernels/
qubes-prefs default_kernel
