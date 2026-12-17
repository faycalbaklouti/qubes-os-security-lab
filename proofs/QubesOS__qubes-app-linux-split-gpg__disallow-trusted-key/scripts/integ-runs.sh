#!/bin/bash
# Called by run-all.sh: waits for /root/e2e/LOCK (up to two hours) and runs
# locked-pass.sh while holding it. flock -o keeps the lock out of the
# children, so nothing started by the tests can hold it afterwards.
cd /root/e2e/SG11398B
flock -o -w 7200 /root/e2e/LOCK bash scripts/locked-pass.sh
echo "locked pass exit $?"
