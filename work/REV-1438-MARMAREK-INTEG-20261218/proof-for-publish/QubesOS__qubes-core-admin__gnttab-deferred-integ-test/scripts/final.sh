#!/bin/bash
# dom0: undo setup.sh: remove the helper and the 7.3.9 VM kernel packages,
# check that no test qube is left and rpm -V is as before, release LOCK.
set -u
LANE=gnttab-integ
D=/root/e2e/$LANE
BID=$(cat /proc/sys/kernel/random/boot_id)
rm -f /usr/share/qubes/tests-data/free-mapped-grants
rm -rf /run/gnttab-integ
rpm -e kernel-latest-qubes-vm-7.3.9-1.qubes.fc41.x86_64 kernel-latest-modules-7.3.9-1.qubes.fc41.x86_64 kernel-latest-devel-7.3.9-1.qubes.fc41.x86_64 \
    kernel-latest-qubes-vm-7.3.9-104.qubes.fc41.x86_64 kernel-latest-modules-7.3.9-104.qubes.fc41.x86_64 kernel-latest-devel-7.3.9-104.qubes.fc41.x86_64 2>&1 | tail -4
RC=${PIPESTATUS[0]}
rpm -V qubes-core-dom0 kernel-qubes-vm > "$D/rpmV-after.txt" 2>&1
if diff -q "$D/rpmV-before.txt" "$D/rpmV-after.txt" > /dev/null; then RPMV=same; else RPMV=changed; fi
LEFT="domains $(xl list | grep -c test-inst), libvirt $(virsh -c xen:/// list --all --name 2> /dev/null | grep -c test-inst), volumes $(lvs --noheadings -o lv_name 2> /dev/null | grep -c test-inst)"
echo "$(date -u +%FT%TZ) $LANE END: helper removed, rpm -e of the 7.3.9 kernel-latest packages rc=$RC (kernel-latest packages left: $(rpm -qa 'kernel-latest*' | wc -l)), vm-kernels $(ls /var/lib/qubes/vm-kernels | tr '\n' ' ')default_kernel $(qubes-prefs default_kernel), rpm -V qubes-core-dom0 kernel-qubes-vm $RPMV as before, test-inst left: $LEFT, LOCK released (boot_id $BID)" >> /root/e2e/SWAP.log
systemctl stop gnttab-integ-lock
tail -n 1 /root/e2e/SWAP.log
cat "$D/rpmV-after.txt"
echo FINAL_DONE
