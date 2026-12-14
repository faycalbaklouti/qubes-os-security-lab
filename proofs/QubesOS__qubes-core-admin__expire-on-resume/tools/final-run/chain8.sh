#!/bin/bash
# EXP-U27-ver on lab host: last patched suspend run with the final form of the commit (package 4.3.53-3.u27v)
set -u
W=/srv/e2e/runs/EXP-U27-ver
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain8 waits for chain6 and for the package"
for i in $(seq 1 1500); do grep -q "chain6 done" $W/logs/chain.log 2>/dev/null && [ -f $W/build/final/qubes-core-dom0-4.3.53-3.u27v.fc41.noarch.rpm ] && break; sleep 5; done
{
  echo "==== $(date -u +%FT%TZ) arm final (commit in its final form) package=final"
  bash $W/scripts/swap2.sh final
  bash $W/scripts/reboot-bringup.sh
  cp $W/tools6/* $W/tools/; chmod 755 $W/tools/*
  bash $W/push-tools.sh
  timeout 300 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh push_tools setup" < /dev/null | tail -n 3
  timeout 200 /srv/e2e/lab-u27v/d0 "bash /root/completion-20261212/EXP-U27-ver/tools/call.sh mk_bad setup" < /dev/null
  bash $W/f1-run3.sh f1-s3-final 300 405 40 45 300 0
  python3 $W/analyze-f1.py $W/out/f1-s3-final > /dev/null
  echo "==== $(date -u +%FT%TZ) arm final done"
} >> $W/logs/arm-final.log 2>&1
echo "== $(date -u +%FT%TZ) chain8 done"
