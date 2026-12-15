#!/bin/bash
cd /root/e2e/EXP-11352-ORDER
until grep -q BATCH1-DONE runs/batch1.log 2>/dev/null; do sleep 5; done
bash tools/batch1b.sh > runs/batch1b.log 2>&1
bash tools/batch2.sh > runs/batch2.log 2>&1
bash tools/batch3.sh > runs/batch3.log 2>&1
echo CHAIN-DONE >> runs/chain.log
