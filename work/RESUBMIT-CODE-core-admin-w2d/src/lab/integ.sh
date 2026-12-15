#!/bin/bash
# usage: integ.sh <arm name> <test name>...
# Runs integration tests of the revision's backupdispvm.py the way openQA does:
# qubesd stopped, tests as root. Private lab only.
. /root/e2e/w2d/common.sh
ARM=$1
shift
TEMPLATE=fedora-44-xfce
exec > >(tee $L/26-integ-$ARM.log) 2>&1
ids
run sha256sum $W/tests/backupdispvm_rev.py
echo "=== INTEGRATION TEST, ARM: $ARM ($(rpm -q qubes-core-dom0)) ==="
run grep -c 'admin.property.Get' $POLICY
mark
run systemctl stop qubesd
clean_test_leftovers
guid_for_restore
cd $W/tests
run env HOME=/root QUBES_TEST_TEMPLATES=$TEMPLATE timeout 2700 python3 $W/run_integ.py $TEMPLATE "$@"
kill $GUID_HELPER 2>/dev/null
wait $GUID_HELPER 2>/dev/null
clean_test_leftovers
run systemctl start qubesd
sleep 5
run systemctl is-active qubesd
jpolicy
echo "--- leftovers:"
qvm-ls --raw-data --fields NAME,CLASS,STATE 2>&1 | grep -E '^(test-|disp-backup)'
xl list | awk 'NR>1 {print $1}' | grep -E '^(test-|disp-backup)'
echo "=== integration test, $ARM, done $(date -u +%FT%TZ) ==="
