#!/bin/bash
# Interleaved A/B in the R4.3 lab dom0: release4.3 (d092db8b) and release4.3 with the fix commit, two sessions each,
# in turn; copy of PERF-QUBESD-STARTUP-20261217 ab-run.sh with this lab's paths and packages.
# usage: systemd-run --unit rev1046-ab bash /root/rev1046/ab-run.sh [<label suffix>]
set -u
D=/root/rev1046
SUF=${1:-}
STOCK=$D/rpms/qubes-core-dom0-4.3.55-1.r43main.fc41.noarch.rpm
PR=$D/rpms/qubes-core-dom0-4.3.55-1.r43pr.fc41.noarch.rpm
sha256sum "$STOCK" "$PR" > "$D/results/ab-rpms$SUF.sha256"
for arm in stock-a:$STOCK pr-a:$PR stock-b:$STOCK pr-b:$PR; do
    bash "$D/session-ab.sh" "${arm%%:*}$SUF" "${arm#*:}"
done
touch "$D/results/done-ab$SUF"
