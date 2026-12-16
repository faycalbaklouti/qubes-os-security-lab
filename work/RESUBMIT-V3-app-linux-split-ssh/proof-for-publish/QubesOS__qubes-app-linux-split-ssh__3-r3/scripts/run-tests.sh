#!/bin/bash
# Run tests/splitssh through the Qubes test runner, which needs qubesd stopped: run-tests.sh <template> <label> [test names]
. /root/proof/scripts/lib.sh
T=$1; LABEL=$2; shift 2
NAMES=""
if [ $# -eq 0 ]; then NAMES="splitssh.tests/TC_00_Direct_$T"; else for t in "$@"; do NAMES="$NAMES splitssh.tests/TC_00_Direct_$T/$t"; done; fi
{
hdr "tests: template $T, package in the template: $(cat $D/state.$T)"
echo "dom0 test package: $(rpm -q qubes-split-ssh-dom0)"
names $T; waitq; timeout 300 qvm-shutdown --wait $V $C $T 2>/dev/null
systemctl stop qubesd
echo "\$ systemctl stop qubesd; QUBES_TEST_TEMPLATES=$T python3 -m qubes.tests.run -v$NAMES"
QUBES_TEST_TEMPLATES=$T timeout 10800 python3 -m qubes.tests.run -v $NAMES
echo "(exit $?)"
systemctl start qubesd; waitq
hdr "tests done"
} 2>&1 | tee $D/logs/tests-$T-$LABEL.log
