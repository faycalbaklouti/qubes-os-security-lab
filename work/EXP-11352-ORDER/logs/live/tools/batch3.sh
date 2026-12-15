#!/bin/bash
cd /root/e2e/EXP-11352-ORDER
D=tools/run.sh
bash $D runtime_case C1-restart restart
bash $D runtime_case C2-sigkill sigkill
bash $D runtime_case C3-exception exception
bash $D runtime_case C4-reload reload
for i in 1 2 3 4 5; do bash $D switch_fresh D1-fresh-$i; done
for i in 1 2 3 4 5 6 7 8 9 10; do bash $D switch_stale D2-stale-$i; done
bash $D stress_case E1-stress-1
bash $D stress_case E1-stress-2
echo BATCH3-DONE
