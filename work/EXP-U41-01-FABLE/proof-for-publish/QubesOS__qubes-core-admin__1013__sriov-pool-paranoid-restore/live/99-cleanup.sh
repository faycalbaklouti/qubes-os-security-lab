#!/bin/bash
. /root/sriov-test/lib.sh
exec > >(tee "$LOGS/99-cleanup.log") 2>&1
ids
[ "$(cat "$D/variant" 2>/dev/null || echo stock)" = stock ] || { echo "run 04-install.sh stock first"; exit 1; }
for q in $(qvm-ls --raw-list | grep -E '^disp[0-9]+$'); do
  [ "$(qvm-prefs "$q" template 2>/dev/null)" = "$TPL" ] && run qvm-kill "$q"
done
for q in "$TPL" "$STORE"; do
  qvm-check -q --running "$q" 2>/dev/null && run qvm-shutdown --wait --timeout 90 "$q"
  qvm-check -q "$q" 2>/dev/null && run qvm-remove -f "$q"
done
echo 0 > "/sys/bus/pci/devices/$PF/sriov_numvfs"
echo "sriov_numvfs=$(cat /sys/bus/pci/devices/$PF/sriov_numvfs)"
echo "test qubes left: $(qvm-ls --raw-list | grep -c -E "^($TPL|$STORE|disp-backup-restore)\$")"
run rpm -V qubes-core-dom0
echo "=== cleanup done $(date -u +%FT%TZ)"
