#!/bin/bash
# RESUBMIT-V3-core-admin: install the patched or the signed stock qubes-core-dom0 in the lab's dom0. usage: swap.sh patched|stock
set -u
WHICH=$1; W=/srv/e2e/runs/RESUBMIT-V3-core-admin; B=$W/build; D0=/srv/e2e/lab-rv3ca/d0
case $WHICH in
  patched) RPM=$B/patched/qubes-core-dom0-4.3.53-4.rv3ca.fc41.noarch.rpm; OPT="-Uvh" ;;
  stock)   RPM=$B/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm; OPT="-Uvh --oldpackage" ;;
  *) echo "usage: $0 patched|stock"; exit 2 ;;
esac
N=$(basename $RPM); F=/usr/lib/python3.13/site-packages/qubes/api/internal.py; DR=/root/completion-20261212/RESUBMIT-V3-core-admin/rpm
echo "== $(date -u +%FT%TZ) L0 boot_id $(cat /proc/sys/kernel/random/boot_id): swap to $WHICH: $N sha256 $(sha256sum < $RPM | cut -c1-64)"
timeout 120 $D0 "mkdir -p $DR && cat > $DR/$N" < $RPM
timeout 600 $D0 "cat /proc/sys/kernel/random/boot_id; echo before: \$(rpm -q qubes-core-dom0) \$(sha256sum < $F | cut -c1-64); sha256sum $DR/$N; rpm -K $DR/$N; rpm $OPT $DR/$N 2>&1 | tail -n 3; echo after: \$(rpm -q qubes-core-dom0) \$(sha256sum < $F | cut -c1-64); echo \"lines of this fix in internal.py: \$(grep -c 'The resume tasks start after this loop' $F)\"; echo \"rpm -V (without __pycache__ and /var/run/qubes): [\$(rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes | tr '\\n' ' ')]\"; systemctl is-active qubesd" < /dev/null
echo "== swap $WHICH done $(date -u +%FT%TZ)"
