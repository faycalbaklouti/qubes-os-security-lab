#!/bin/bash
set -u
C=/srv/e2e/u36v/vm/mux/ssh_config
W=/root/e2e/EXP-U36-VER-GPT2
S=$1
LOG=$2
shift 2
if ssh -F $C dom0 "test -e $W/$LOG"; then
    echo "REFUSED: $W/$LOG exists already"
    exit 1
fi
ssh -F $C dom0 "cd $W && { nohup bash steps/$S.sh $* > $LOG 2>&1 < /dev/null & }"
echo "STARTED $S log=$LOG $(date -u +%FT%TZ)" | tee -a /srv/e2e/u36v/logs/steps.txt
