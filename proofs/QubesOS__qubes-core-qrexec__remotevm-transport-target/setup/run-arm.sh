#!/bin/bash
# Run the non-interactive checks of one arm and keep the output under /root/adv20/logs/<arm>/.
# usage: run-arm.sh ARM [kit-only]
ARM=${1:?arm name}
D=/root/adv20/logs/$ARM
mkdir -p "$D"
P=a20 bash /root/adv20/run/repro-run.sh > "$D/regression-test.txt" 2>&1
echo "regression test exit code $?" >> "$D/regression-test.txt"
cat "$D/regression-test.txt"
[ "${2:-}" = kit-only ] && exit 0
bash /root/adv20/run/poc-h0201-noninteractive.sh > "$D/remotevm-cases.txt" 2>&1
bash /root/adv20/run/poc-regression.sh > "$D/must-keep-working.txt" 2>&1
grep -c '^### ' "$D/remotevm-cases.txt" "$D/must-keep-working.txt"
