#!/bin/bash
# EXP-U27-ver on lab host: after the finding-02 runs, one more patched suspend run: long rule list and diagnostics
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain5 waits for chain4b"
for i in $(seq 1 1500); do grep -q "chain4b done" $W/logs/chain.log 2>/dev/null && break; sleep 5; done
{
  echo "==== $(date -u +%FT%TZ) arm patched3 (long rule list, diagnostics) package=patched"
  bash $W/scripts/swap.sh patched
  bash $W/scripts/reboot-bringup.sh
  cp $W/tools3/* $W/tools/; chmod 755 $W/tools/*
  bash $W/push-tools.sh
  timeout 300 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh push_tools setup" < /dev/null | tail -n 3
  timeout 200 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh mk_bad setup" < /dev/null
  bash $W/f1-run2.sh f1-s3-patched3 300 405 40 45 300 0
  python3 $W/analyze-f1.py $W/out/f1-s3-patched3 > /dev/null
  echo "==== $(date -u +%FT%TZ) arm patched3 done"
} >> $W/logs/arm-patched3.log 2>&1
echo "== $(date -u +%FT%TZ) chain5 done"
