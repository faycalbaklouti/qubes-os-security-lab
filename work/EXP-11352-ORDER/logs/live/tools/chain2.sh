#!/bin/bash
cd /root/e2e/EXP-11352-ORDER
until grep -q CHAIN-DONE runs/chain.log 2>/dev/null; do sleep 5; done
bash tools/batch4.sh > runs/batch4.log 2>&1
echo CHAIN2-DONE >> runs/chain2.log
