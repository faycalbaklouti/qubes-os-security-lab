#!/bin/bash
# RESUBMIT-V3-core-admin: the patched and the stock-again arms, started again after the first patched attempt hung at the disk-unlock prompt
set -u
W=/srv/e2e/runs/RESUBMIT-V3-core-admin; D0=/srv/e2e/lab-rv3ca/d0
exec >> $W/logs/chain.log 2>&1
echo "== $(date -u +%FT%TZ) chain2 start; load $(cut -d' ' -f1-3 /proc/loadavg); KSM run=$(cat /sys/kernel/mm/ksm/run)"
timeout 60 $D0 'cat /proc/sys/kernel/random/boot_id; rpm -q qubes-core-dom0; sha256sum /usr/lib/python3.13/site-packages/qubes/api/internal.py' < /dev/null
bash $W/scripts/arm.sh patched keep; echo "== $(date -u +%FT%TZ) patched done"
bash $W/scripts/arm.sh reverted stock; echo "== $(date -u +%FT%TZ) reverted done"
timeout 120 $D0 'rpm -q qubes-core-dom0; echo "rpm -V (without __pycache__ and /var/run/qubes): [$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr "\n" " ")]"' < /dev/null
echo "== $(date -u +%FT%TZ) CHAIN_DONE"
