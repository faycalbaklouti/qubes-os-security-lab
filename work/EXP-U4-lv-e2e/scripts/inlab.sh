#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/EXP-U4-lv-e2e
mkdir -p $W/logs
LAB=u4v
R=/root/completion-20261212/EXP-U4-lv-e2e/live-detach.sh
S="ssh -F $W/mux/ssh_config $LAB"
cat $W/live-detach.sh | $S "cat > $R"
timeout 900 $S "bash $R $1 $2" 2>&1 | tee $W/logs/live_$1_$2.txt
