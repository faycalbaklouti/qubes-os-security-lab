#!/bin/bash
# Run one integration test of qubes-core-admin in dom0 with qubesd stopped, on the installed package
# or on a given RPM (restored to stock afterwards), and remove whatever the test leaves behind.
# usage: integ.sh <label> <test id> [rpm]
set -u
D=/root/e2e/PERF-855-BEN
LABEL=$1; TEST=$2; RPM=${3:-}
STOCK=/root/e2e/RESUBMIT-CODE-core-admin-client-w2a/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
BOOT=$(cat /proc/sys/kernel/random/boot_id)
LOG=$D/results/integ-$LABEL.log
echo "$(date -u +%FT%TZ) PERF-855-BEN START: integration test $TEST ($LABEL) with qubesd stopped, package ${RPM:-installed}, holding LOCK (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$RPM" >/dev/null && echo "$(date -u +%FT%TZ) PERF-855-BEN SWAP installed $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> /root/e2e/SWAP.log
fi
echo "== installed: $(rpm -q qubes-core-dom0) $(date -u +%FT%TZ)" > "$LOG"
systemctl stop qubesd
(cd / && timeout 600 python3 -m qubes.tests.run -v "$TEST" >> "$LOG" 2>&1; echo "integ exit=$?" >> "$LOG")
systemctl start qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
for d in $(xl list | awk '/^test-/{print $1}'); do xl destroy "$d"; done
for d in $(virsh -c xen:/// list --all --name | grep '^test-'); do virsh -c xen:/// undefine "$d" >/dev/null; done
for q in $(qvm-ls --raw-list | grep '^test-'); do qvm-remove -f "$q"; done
for lv in $(lvs --noheadings -o lv_name qubes_dom0 | tr -d ' ' | grep '^vm-test-inst'); do lvremove -f "qubes_dom0/$lv" >/dev/null; done
rm -rf /var/lib/qubes/appvms/test-inst-*
echo "leftovers: xl=$(xl list | grep -c '^test-') virsh=$(virsh -c xen:/// list --all --name | grep -c '^test-') qubes=$(qvm-ls --raw-list | grep -c '^test-') lvs=$(lvs --noheadings -o lv_name qubes_dom0 | grep -c vm-test-inst) dirs=$(ls -d /var/lib/qubes/appvms/test-inst-* 2>/dev/null | wc -l)" >> "$LOG"
if [ -n "$RPM" ]; then
    rpm -Uvh --oldpackage --replacepkgs "$STOCK" >/dev/null
    systemctl restart qubesd
    for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
    echo "restored: $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')" >> "$LOG"
    echo "$(date -u +%FT%TZ) PERF-855-BEN SWAP END restored stock $(rpm -q qubes-core-dom0) (boot_id $BOOT)" >> /root/e2e/SWAP.log
fi
echo "$(date -u +%FT%TZ) PERF-855-BEN END: integration test $LABEL done, test qubes and their volumes removed, LOCK released (boot_id $BOOT)" >> /root/e2e/SWAP.log
tail -40 "$LOG"
