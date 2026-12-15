#!/bin/bash
D0=/srv/e2e/u55v/d0
nohup /srv/e2e/scripts/unlock-lab.sh u55v > /srv/e2e/u55v/logs/unlock1.log 2>&1 < /dev/null &
sleep 2
timeout 60 $D0 'nohup sh -c "qvm-shutdown --all --wait --timeout 300; systemctl reboot" > /root/completion-20261212/EXP-U55-ver/reboot1.log 2>&1 < /dev/null & echo started' || true
echo REBOOT_REQUESTED $(date -u +%FT%TZ)
