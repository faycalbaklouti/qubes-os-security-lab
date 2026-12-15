#!/bin/bash
# EXP-U27-ver on e2e1: create the test qubes, copy the tools, then run the patched arm
set -u
W=/srv/e2e/runs/EXP-U27-ver; D0=/srv/e2e/lab-u27v/d0
timeout 1500 $D0 "bash -s" < $W/scripts/create.sh > $W/logs/create.log 2>&1
bash $W/push-tools.sh >> $W/logs/create.log 2>&1
timeout 300 $D0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh push_tools setup" < /dev/null >> $W/logs/create.log 2>&1
bash $W/scripts/arm.sh patched patched 0
