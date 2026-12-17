#!/bin/bash
# dom0 (testhost): remove everything this lane added.
set -u
LANE=gnttab-test
BID=$(cat /proc/sys/kernel/random/boot_id)
for q in caller caller-b caller-d caller-d2 caller-n peer peer-n netqube standalone-test; do
    qvm-check -q "$q" 2>/dev/null || continue
    qvm-shutdown --wait --timeout 60 "$q" 2>/dev/null || qvm-kill "$q" 2>/dev/null
    qvm-remove -f "$q" && echo "removed $q"
done
rm -f /etc/qubes/policy.d/30-gnttab-test.policy
exec 9>/root/e2e/LOCK
flock -w 600 9 || { echo LOCK_TIMEOUT; exit 1; }
PKGS=$(rpm -qa 'kernel-latest-*' | grep -E '^kernel-latest-(modules|devel|qubes-vm)-7\.3\.9-(1|101|102|103|104)\.qubes\.fc41' | sort)
echo "$(date -u +%FT%TZ) $LANE START: removing the VM kernel packages this lane added: $(echo $PKGS), holding LOCK (boot_id $BID)" >> /root/e2e/SWAP.log
[ -n "$PKGS" ] && rpm -e $PKGS
RC=$?
LEFT=$(rpm -qa 'kernel-latest-*' | grep -c -E '^kernel-latest-(modules|devel|qubes-vm)-7\.3\.9-(1|101|102|103|104)\.')
echo "$(date -u +%FT%TZ) $LANE END: rpm -e rc=$RC, lane packages left=$LEFT, vm-kernels now: $(ls /var/lib/qubes/vm-kernels | tr '\n' ' '), default_kernel $(qubes-prefs default_kernel), throwaway qubes left: $(qvm-ls --raw-list | grep -c gnttab-test) (boot_id $BID)" >> /root/e2e/SWAP.log
tail -n 2 /root/e2e/SWAP.log
rpm -V kernel-qubes-vm qubes-core-dom0 qubes-kernel-vm-support; echo "rpm -V rc=$?"
