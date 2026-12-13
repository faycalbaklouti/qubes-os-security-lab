#!/bin/bash
L=/root/completion-20261212/EXP-U17-REV2
while systemctl is-active -q u17r2-all; do sleep 10; done
echo "$(date -u +%FT%TZ) chain finished: $(tail -n 1 $L/logs/all.log)"
bash $L/followup.sh
bash $L/newqubesd.sh > $L/logs/newqubesd.log 2>&1
echo "$(date -u +%FT%TZ) done  newqubesd: $(grep -h -E '^e2e-u17r2-plain:|SCRIPT_DONE' $L/logs/newqubesd.log | tr '\n' ' ')"
echo AFTER_DONE
