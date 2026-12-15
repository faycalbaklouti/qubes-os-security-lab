#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56/bochs
cp "$D/arms/xen-4.22.0-stock.gz" "$D/arms/xen-4.22.0-sweep.gz"
: >"$D/sweep-results.txt"
for f in 1 0; do
    for t in $(cat "$D/sweep-tests.txt"); do
        echo "$t $f"
    done
done | xargs -P 2 -L 1 sh -c '
    sh '"$D"'/bochs-run.sh sweep "$0" "$1" 300 >/dev/null 2>&1
    r=$(grep -h "Test result:" '"$D"'/runs/sweep-"$0"-fred"$1"/serial.log 2>/dev/null | tail -1 | tr -d "\r")
    echo "$0 fred=$1 ${r:-NO-RESULT}" | tee -a '"$D"'/sweep-results.txt'
echo SWEEP-END
