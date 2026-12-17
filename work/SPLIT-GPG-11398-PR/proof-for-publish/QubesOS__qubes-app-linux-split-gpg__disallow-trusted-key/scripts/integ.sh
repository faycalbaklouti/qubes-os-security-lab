#!/bin/bash
# Usage: flock -w 1800 /root/e2e/LOCK bash scripts/integ.sh <label> <test>...
# The split-gpg integration tests of the PR branch (tests-branch/ on
# PYTHONPATH) with qubesd stopped, as qubes.tests needs; afterwards only
# test-inst-* qubes and volumes are removed.
set -u
cd /root/e2e/SG11398; . ./lib.sh
LABEL=$1; shift
LOG=$D/logs/integ-$LABEL.log
BOOT=$(cat /proc/sys/kernel/random/boot_id)
suspended() { dmsetup info -c --noheadings -o name,attr | awk '$2 ~ /s/' | wc -l; }
leftovers() {
    echo "test-inst qubes: $(qvm-ls --raw-list 2>/dev/null | grep -c '^test-inst-'), domains: $(xl list | grep -c '^test-inst-'), volumes: $(lvs --noheadings -o lv_name 2>/dev/null | grep -c 'vm-test-inst-'), policy 10-test: $(ls /etc/qubes/policy.d/10-test.policy 2>/dev/null | wc -l), suspended dm devices: $(suspended)"
}
{
    header
    echo "tests: $(sha256sum tests-branch/splitgpg/tests.py | cut -c1-16) tests-branch/splitgpg/tests.py"
    echo "before: $(leftovers)"
} > "$LOG"
if [ "$(qvm-ls --raw-list | grep -c '^test-inst-')" != 0 ] || [ -e /etc/qubes/policy.d/10-test.policy ]; then
    echo "test qubes or test policy already present, not starting" | tee -a "$LOG"
    exit 1
fi
echo "$(date -u +%FT%TZ) SG11398 START: split-gpg integration tests ($LABEL) with qubesd stopped, tests of the PR branch on PYTHONPATH, no dom0 package changed, holding LOCK (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
systemctl stop qubesd
(cd / && QUBES_TEST_TEMPLATES="$(tpl stock) $(tpl patched) $(tpl reverted)" PYTHONPATH=$D/tests-branch timeout 3000 python3 $D/scripts/integ-run.py -v "$@" >> "$LOG" 2>&1; echo "integ exit=$?" >> "$LOG")
systemctl start qubesd
for i in $(seq 120); do qvm-ls --raw-list >/dev/null 2>&1 && break; sleep 1; done
for d in $(xl list | awk '/^test-inst-/{print $1}'); do xl destroy "$d"; done
for q in $(qvm-ls --raw-list | grep '^test-inst-'); do qvm-remove -f "$q"; done
for lv in $(lvs --noheadings -o vg_name,lv_name | awk '$2 ~ /^vm-test-inst-/{print $1 "/" $2}'); do lvremove -f "$lv" >/dev/null; done
rm -rf /var/lib/qubes/appvms/test-inst-*
echo "after: $(leftovers)" >> "$LOG"
echo "$(date -u +%FT%TZ) SG11398 END: integration tests ($LABEL) done, test qubes and their volumes removed ($(leftovers)), qubesd running, LOCK released (boot_id $BOOT)" >> /root/e2e/SWAP.log
tail -60 "$LOG"
