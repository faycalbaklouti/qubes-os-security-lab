#!/bin/bash
# run-pr19.sh <tag>: run the #19 scenario in e2e-l7-win, log to runs/pr19-<tag>.txt
L=/root/e2e/L7
echo "=== pr19 $1 $(date -u +%FT%TZ) (dom0: wps e2e-l7-win -tag $1 < l7b-pr19.ps1)" > $L/runs/pr19-$1.txt
$L/wps e2e-l7-win -tag $1 < $L/wintests/l7b-pr19.ps1 >> $L/runs/pr19-$1.txt 2>&1
cat $L/runs/pr19-$1.txt
