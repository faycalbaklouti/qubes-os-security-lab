#!/bin/bash
# stop the r255 arm run (patterns live in this file, so the caller's command line cannot match them)
W=/srv/qubes-lab/runs/REV-255-UKI
P=$(pgrep -f 'bin/run-arms[.]sh|bin/arm[.]sh |r255-watch[.]py /srv/e2e/r255/vm' | tr '\n' ' ')
echo "stopping arm processes: $P"; [ -n "$P" ] && kill $P
Q=$(cat /srv/e2e/r255/vm/qemu.pid 2>/dev/null); [ -n "$Q" ] && kill "$Q" && echo "stopped QEMU $Q"
sleep 3
TAG=${1:-attempt}
cd $W/logs
[ -f arms-summary.txt ] && mv arms-summary.txt arms-summary-$TAG.txt
for f in arm-M0-maint.txt arm-M0-maint.result; do [ -f $f ] && mv $f ${f%.*}-$TAG.${f##*.}; done
cp /srv/e2e/r255/vm/com1-boot.log arm-M0-maint-$TAG-com1.log
ls | grep -E "$TAG" 
