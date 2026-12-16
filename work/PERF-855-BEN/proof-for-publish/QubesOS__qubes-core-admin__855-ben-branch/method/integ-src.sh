#!/bin/bash
# Run one integration test of qubes-core-admin in dom0 with qubesd stopped, with the code of a
# source tree on PYTHONPATH in place of the installed package (which stays untouched), and remove
# whatever the test leaves behind.
# usage: integ-src.sh <label> <test id> <source tree>
set -u
D=/root/e2e/PERF-855-BEN
LABEL=$1; TEST=$2; SRC=$3
BOOT=$(cat /proc/sys/kernel/random/boot_id)
LOG=$D/results/integ-$LABEL.log
echo "$(date -u +%FT%TZ) PERF-855-BEN START: integration test $TEST ($LABEL) with qubesd stopped, code of $(cat $SRC/SOURCE_COMMIT) on PYTHONPATH, installed package untouched ($(rpm -q qubes-core-dom0)), holding LOCK (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
{
    echo "== $(date -u +%FT%TZ) boot_id $BOOT KSM run=$(cat /sys/kernel/mm/ksm/run)"
    echo "== installed: $(rpm -q qubes-core-dom0 python3-libvirt libvirt-daemon-driver-libxl xen-runtime | tr '\n' ' ')"
    echo "== code: $SRC at $(cat $SRC/SOURCE_COMMIT)"
    sha256sum $SRC/qubes/ext/block.py $SRC/qubes/ext/pci.py $SRC/qubes/tests/integ/devices_block.py
    (cd / && PYTHONPATH=$SRC python3 -c 'import qubes.ext.block; print("qubes.ext.block from", qubes.ext.block.__file__)')
} > "$LOG" 2>&1
systemctl stop qubesd
(cd / && PYTHONPATH=$SRC timeout 600 python3 -m qubes.tests.run -v "$TEST" >> "$LOG" 2>&1; echo "integ exit=$?" >> "$LOG")
systemctl start qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
for d in $(xl list | awk '/^test-/{print $1}'); do xl destroy "$d"; done
for d in $(virsh -c xen:/// list --all --name | grep '^test-'); do virsh -c xen:/// undefine "$d" >/dev/null; done
for q in $(qvm-ls --raw-list | grep '^test-'); do qvm-remove -f "$q"; done
for lv in $(lvs --noheadings -o lv_name qubes_dom0 | tr -d ' ' | grep '^vm-test-inst'); do lvremove -f "qubes_dom0/$lv" >/dev/null; done
rm -rf /var/lib/qubes/appvms/test-inst-*
echo "leftovers: xl=$(xl list | grep -c '^test-') virsh=$(virsh -c xen:/// list --all --name | grep -c '^test-') qubes=$(qvm-ls --raw-list | grep -c '^test-') lvs=$(lvs --noheadings -o lv_name qubes_dom0 | grep -c vm-test-inst) dirs=$(ls -d /var/lib/qubes/appvms/test-inst-* 2>/dev/null | wc -l)" >> "$LOG"
echo "installed after: $(rpm -q qubes-core-dom0); rpm -V: $(rpm -V qubes-core-dom0 | tr '\n' ' ')" >> "$LOG"
echo "$(date -u +%FT%TZ) PERF-855-BEN END: integration test $LABEL done, test qubes and their volumes removed, LOCK released (boot_id $BOOT)" >> /root/e2e/SWAP.log
tail -12 "$LOG"
