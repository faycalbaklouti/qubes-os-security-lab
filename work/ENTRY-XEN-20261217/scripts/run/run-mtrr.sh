#!/bin/sh
set -u
cd /root/e2e/ENTRY-XEN-20261217 || exit 1
for v in nopt pt; do
    ./cachebench 7 8 > cachebench-$v.txt &
    b=$!
    sleep 2
    date -u +"== xtf $v start %s.%N"
    sh run-one.sh e2e-entryxen-mtrr-$v | grep -v '^libxl: info'
    date -u +"== xtf $v end %s.%N"
    wait $b
done
