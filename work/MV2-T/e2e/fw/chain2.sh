#!/bin/bash
cd /root/e2e/MV2-T/fw
until grep -q CASES-DONE run-all.log; do sleep 10; done
./run_cases2.sh . plan2.txt > run-all2.log 2>&1
