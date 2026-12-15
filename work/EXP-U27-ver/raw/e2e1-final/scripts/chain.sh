#!/bin/bash
# EXP-U27-ver on e2e1: after the first patched run, switch to the single-process watchers and run
# the patched arm again and then the reverted arm (stock package), with identical tools and parameters
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain waits for the first patched run"
for i in $(seq 1 120); do grep -q "arm patched done" $W/logs/arm-patched.log 2>/dev/null && break; sleep 5; done
echo "== $(date -u +%FT%TZ) installing the lighter tools"
mkdir -p $W/tools-v1 && mv $W/tools/* $W/tools-v1/ && cp $W/tools-v2/* $W/tools/ && chmod 755 $W/tools/*
cp $W/staged/arm.sh $W/scripts/arm.sh; cp $W/staged/analyze-f1.py $W/analyze-f1.py; chmod 755 $W/scripts/arm.sh
timeout 60 /srv/e2e/lab-u27v/d0 'rm -f /root/completion-20261212/EXP-U27-ver/tools/qdbwatch.sh /root/completion-20261212/EXP-U27-ver/tools/nftwatch.sh' < /dev/null
bash $W/scripts/arm.sh patched2 keep 0 300 405 40 45 300
bash $W/scripts/arm.sh reverted stock 60 300 405 40 45 300
echo "== $(date -u +%FT%TZ) chain done"
