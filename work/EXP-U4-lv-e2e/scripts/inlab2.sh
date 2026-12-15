#!/bin/bash
W=/srv/qubes-lab/runs/completion-20261212/EXP-U4-lv-e2e
mkdir -p $W/logs
LAB=u4v
N=$(basename $1)
R=/root/completion-20261212/EXP-U4-lv-e2e/$N
S="ssh -F $W/mux/ssh_config $LAB"
cat $W/$N | $S "cat > $R"
shift
timeout 1800 $S "bash $R $*" 2>&1
