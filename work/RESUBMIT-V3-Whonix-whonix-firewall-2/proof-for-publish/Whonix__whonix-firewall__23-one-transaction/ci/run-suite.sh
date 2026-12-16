#!/bin/bash
set -o errexit -o nounset -o pipefail
name="$1"
rm -rf /w && cp -a "/trees/$name" /w && cd /w
rc=0; CI=true ./tests/test_firewall_dry_run.sh /out/$name > /out/$name.suite.log 2>&1 || rc=$?
echo "$name: dry-run rc=$rc $(grep -E 'Results:' /out/$name.suite.log | sed 's/.*Results: //')"
grep -E 'FAIL' /out/$name.suite.log | sed "s|^|  $name |" || true
rc2=0; CI=true ./tests/test_reloadfirewall_errexit.sh > /out/$name.errexit.log 2>&1 || rc2=$?
echo "$name: reloadfirewall_errexit rc=$rc2"
