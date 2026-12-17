#!/bin/bash
# Interleaved A/B in the R4.4 lab dom0: stock (main fb2b66d8) and PR RPMs, two sessions each, in turn.
# usage: systemd-run --unit pqs-ab bash /root/pqs/ab-run.sh [<label suffix>]
set -u
D=/root/pqs
SUF=${1:-}
STOCK=$D/rpms/qubes-core-dom0-4.4.1-1.pqsmain.fc41.noarch.rpm
PR=$D/rpms/qubes-core-dom0-4.4.1-1.pqspr.fc41.noarch.rpm
sha256sum "$STOCK" "$PR" > "$D/results/ab-rpms$SUF.sha256"
for arm in stock-a:$STOCK pr-a:$PR stock-b:$STOCK pr-b:$PR; do
    bash "$D/session-ab.sh" "${arm%%:*}$SUF" "${arm#*:}"
done
touch "$D/results/done-ab$SUF"
