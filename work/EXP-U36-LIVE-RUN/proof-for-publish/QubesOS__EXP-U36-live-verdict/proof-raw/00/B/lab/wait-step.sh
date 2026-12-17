#!/bin/bash
set -u
C=/srv/e2e/u36v/vm/mux/ssh_config
W=/root/e2e/EXP-U36-VER-GPT2
LOG=$1
until ssh -F $C dom0 "grep -q '^# END' $W/$LOG" 2>/dev/null; do
    sleep 20
done
echo "ENDED $LOG $(date -u +%FT%TZ)" | tee -a /srv/e2e/u36v/logs/steps.txt
ssh -F $C dom0 "grep '^# END' $W/$LOG; grep -c '(rc=' $W/$LOG; wc -l < $W/$LOG"
