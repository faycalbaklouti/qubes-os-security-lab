#!/bin/bash
cd /root/e2e/EXP-11352-ORDER
D=tools/run.sh
for i in 1 2 3 4 5 6 7 8; do bash $D stop_and_restart B2-force-$i force; done
for i in 1 2 3 4 5; do bash $D stop_and_restart B3-guest-$i guest; done
for i in 1 2 3 4 5; do bash $D stop_and_restart B4-kill-$i kill; done
for i in 1 2 3 4 5; do bash $D stop_and_restart B5-both-$i both; done
echo BATCH2-DONE
