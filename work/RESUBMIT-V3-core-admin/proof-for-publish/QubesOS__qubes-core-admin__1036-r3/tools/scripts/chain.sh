#!/bin/bash
# RESUBMIT-V3-core-admin: the three arms in order: the stock package as installed, the patched package, the signed stock package again
set -u
W=/srv/e2e/runs/RESUBMIT-V3-core-admin
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain start; load $(cut -d' ' -f1-3 /proc/loadavg); KSM run=$(cat /sys/kernel/mm/ksm/run)"
bash $W/scripts/arm.sh baseline keep; echo "== $(date -u +%FT%TZ) baseline done"
bash $W/scripts/arm.sh patched patched; echo "== $(date -u +%FT%TZ) patched done"
bash $W/scripts/arm.sh reverted stock; echo "== $(date -u +%FT%TZ) reverted done"
timeout 120 /srv/e2e/lab-rv3ca/d0 'rpm -q qubes-core-dom0; echo "rpm -V (without __pycache__ and /var/run/qubes): [$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr "\n" " ")]"' < /dev/null
echo "== $(date -u +%FT%TZ) CHAIN_DONE"
