#!/bin/bash
# dom0: take /root/e2e/LOCK for the session, add the two 7.3.9 VM kernel
# package sets (additive, nothing replaced) and the test helper at its
# installed path. Undone by final.sh.
set -u
LANE=gnttab-integ
D=/root/e2e/$LANE
BID=$(cat /proc/sys/kernel/random/boot_id)
KSM=$(cat /sys/kernel/mm/ksm/run)
systemd-run --quiet --unit=gnttab-integ-lock flock -n /root/e2e/LOCK sleep 21600
sleep 2
if ! systemctl is-active -q gnttab-integ-lock; then
    echo LOCK_BUSY
    systemctl reset-failed gnttab-integ-lock 2>/dev/null
    exit 1
fi
rpm -V qubes-core-dom0 kernel-qubes-vm > "$D/rpmV-before.txt" 2>&1
echo "rpm -V before: $(wc -l < "$D/rpmV-before.txt") lines"
echo "$(date -u +%FT%TZ) $LANE START: core-admin integration test for the deferred grant race (QubesOS/qubes-linux-kernel#1438) with qubesd stopped during each test window after a quiet check; 4.3.53 tree plus the test on PYTHONPATH; adding VM kernel packages kernel-latest 7.3.9-1 (official) and 7.3.9-104 (PR build) without replacing any package, default_kernel stays $(qubes-prefs default_kernel); helper /usr/share/qubes/tests-data/free-mapped-grants (new file); throwaway qubes test-inst-*; holding LOCK (boot_id $BID, KSM run=$KSM)" >> /root/e2e/SWAP.log
cd "$D/kit/rpms" || exit 1
rpm -K kernel-latest-*7.3.9-1.qubes*.rpm | sed 's/^/sig: /'
rpm -ivh --oldpackage ./*.rpm 2>&1 | tail -8
RC=${PIPESTATUS[0]}
echo "$(date -u +%FT%TZ) $LANE SWAP: rpm -i of kernel-latest(-qubes-vm,-modules,-devel) 7.3.9-1 and 7.3.9-104 rc=$RC, vm-kernels now $(ls /var/lib/qubes/vm-kernels | tr '\n' ' ')(boot_id $BID)" >> /root/e2e/SWAP.log
install -m 0644 "$D/kit/free-mapped-grants" /usr/share/qubes/tests-data/free-mapped-grants
sha256sum /usr/share/qubes/tests-data/free-mapped-grants
ls /var/lib/qubes/vm-kernels/
qubes-prefs default_kernel
echo "rpm rc=$RC"
echo SETUP_DONE
