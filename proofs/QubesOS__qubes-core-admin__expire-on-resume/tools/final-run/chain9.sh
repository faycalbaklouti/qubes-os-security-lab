#!/bin/bash
# EXP-U27-ver on lab host: after the final patched run, the stock package again and the same suspend run (revert arm for the final package)
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain9 waits for chain8"
for i in $(seq 1 1500); do grep -q "chain8 done" $W/logs/chain.log 2>/dev/null && break; sleep 5; done
{
  echo "==== $(date -u +%FT%TZ) arm reverted2 (stock package after the final patched package) package=stock"
  bash $W/scripts/swap2.sh stock
  bash $W/scripts/reboot-bringup.sh
  bash $W/push-tools.sh
  timeout 300 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh push_tools setup" < /dev/null | tail -n 3
  timeout 200 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh mk_bad setup" < /dev/null
  bash $W/f1-run3.sh f1-s3-reverted2 300 405 40 45 300 0
  python3 $W/analyze-f1.py $W/out/f1-s3-reverted2 > /dev/null
  echo "==== $(date -u +%FT%TZ) arm reverted2 done"
} >> $W/logs/arm-reverted2.log 2>&1
echo "== $(date -u +%FT%TZ) chain9 done"
