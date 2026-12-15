#!/bin/bash
## usage (inside the container): run-suite.sh <tree dir> <output dir>
set -o errexit -o nounset -o pipefail
tree="$1"; out="$2"
rm -rf /w && cp -a "$tree" /w && cd /w
mkdir -p "$out"
rc=0
CI=true ./tests/test_firewall_dry_run.sh "$out" > "$out/suite.log" 2>&1 || rc=$?
echo "dry-run suite rc=$rc: $(grep -E 'Results:' "$out/suite.log")"
grep -E 'FAIL' "$out/suite.log" || true
rc2=0
CI=true ./tests/test_reloadfirewall_errexit.sh > "$out/errexit.log" 2>&1 || rc2=$?
echo "reloadfirewall errexit rc=$rc2: $(tail -1 "$out/errexit.log")"
