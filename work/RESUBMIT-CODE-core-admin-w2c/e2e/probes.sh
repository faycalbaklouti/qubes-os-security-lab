#!/bin/bash
cd /root/e2e/w2c
for d in 0 3 6; do timeout 200 bash /root/e2e/w2c/s2probe.sh stock-d$d $d > /dev/null 2>&1; done
echo "PROBES-END $(date -u +%T)" >> /root/e2e/w2c/logs/run.log
