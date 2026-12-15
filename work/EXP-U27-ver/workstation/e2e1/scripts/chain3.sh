#!/bin/bash
# EXP-U27-ver on e2e1: after the reverted suspend arm, reboot the lab's dom0 (stock packages again) and run the finding-02 sequence
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain3 waits for the reverted arm"
for i in $(seq 1 500); do grep -q "arm reverted done" $W/logs/arm-reverted.log 2>/dev/null && break; sleep 5; done
echo "== $(date -u +%FT%TZ) chain3: tools for finding 02, then the sequence"
cp $W/f2stage/tools/* $W/tools/; chmod 755 $W/tools/*
bash $W/f2-seq.sh setup-existing stock1 reviewed requires reverted
echo "== $(date -u +%FT%TZ) chain3 done"
