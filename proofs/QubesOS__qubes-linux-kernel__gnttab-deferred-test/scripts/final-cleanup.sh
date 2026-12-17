#!/bin/bash
# dom0: remove this lane's qubes once the real qubesd answers (no integration
# test window open), then its kernel packages under LOCK, then its folder.
set -u
LANE=gnttab-test
BID=$(cat /proc/sys/kernel/random/boot_id)
D=/root/gnttab-test
for i in $(seq 1 1440); do
    if [ "$(systemctl is-active qubesd)" = active ] && ! pgrep -f qubes.tests.run > /dev/null; then
        break
    fi
    sleep 5
done
echo "qubesd $(systemctl is-active qubesd) at $(date -u +%FT%TZ)"
[ "$(systemctl is-active qubesd)" = active ] || { echo QUBESD_NOT_ACTIVE; exit 1; }
echo "$(date -u +%FT%TZ) $LANE NOTE: qubesd active again, removing throwaway qubes gnttab-test-client, -victim, -peer, -net (boot_id $BID)" >> /root/test-host-changes.log
for q in gnttab-test-client gnttab-test-victim gnttab-test-peer gnttab-test-net; do
    qvm-check -q "$q" 2>/dev/null || continue
    qvm-kill "$q" 2>/dev/null
    qvm-remove -f "$q"
    echo "removed $q rc=$?"
done
LEFT=$(qvm-ls --raw-data --fields NAME | grep -c gnttab-test)
echo "qubes left: $LEFT"
bash $D/pkg.sh remove \
    kernel-latest-qubes-vm-7.3.9-1.qubes.fc41.x86_64 kernel-latest-modules-7.3.9-1.qubes.fc41.x86_64 kernel-latest-devel-7.3.9-1.qubes.fc41.x86_64 \
    kernel-latest-qubes-vm-7.3.9-104.qubes.fc41.x86_64 kernel-latest-modules-7.3.9-104.qubes.fc41.x86_64 kernel-latest-devel-7.3.9-104.qubes.fc41.x86_64
PKGS=$(rpm -qa 'kernel-latest*' | wc -l)
KERNELS=$(ls /var/lib/qubes/vm-kernels | tr '\n' ' ')
DEFK=$(qubes-prefs default_kernel)
rpm -V kernel-qubes-vm qubes-kernel-vm-support
RPMV=$?
echo "kernel-latest packages left: $PKGS; vm-kernels: $KERNELS; default_kernel: $DEFK; rpm -V kernel-qubes-vm qubes-kernel-vm-support rc=$RPMV"
echo "$(date -u +%FT%TZ) $LANE END: throwaway qubes removed ($LEFT gnttab-test qubes left), kernel-latest packages left $PKGS, vm-kernels $KERNELS(default_kernel $DEFK, unchanged), rpm -V kernel-qubes-vm qubes-kernel-vm-support rc=$RPMV, folder /root/gnttab-test removed next (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/test-host-changes.log
echo CLEANUP_DONE
rm -rf "$D"
