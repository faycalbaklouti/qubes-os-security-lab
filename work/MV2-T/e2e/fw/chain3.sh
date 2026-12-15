#!/bin/bash
cd /root/e2e/MV2-T/fw
until grep -q CASES-DONE run-all2.log 2>/dev/null; do sleep 10; done
. ./topo.sh normal
netprep > prep3.log 2>&1
./run_cases2.sh . plan3.txt > run-all3.log 2>&1
