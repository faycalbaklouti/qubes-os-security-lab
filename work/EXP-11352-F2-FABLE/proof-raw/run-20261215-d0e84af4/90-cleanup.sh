#!/bin/bash
set -u
. "$(dirname "$0")/lib.sh"
for q in $(qvm-ls --raw-data --fields NAME,CLASS,TEMPLATE | grep "|DispVM|$DVM" | cut -d'|' -f1); do qvm-kill "$q" 2>/dev/null; qvm-remove -f "$q" 2>/dev/null; done
for q in "$P-old" "$P-new" "$C1" "$C2" "$DVM" "$FWDEB" "$FW1" "$FW2" "$UP"; do
    if qvm-check -q "$q" 2>/dev/null; then qvm-kill "$q" 2>/dev/null; fi
done
sleep 3
for q in "$P-old" "$P-new" "$C1" "$C2" "$DVM" "$FWDEB" "$FW1" "$FW2" "$UP"; do
    if qvm-check -q "$q" 2>/dev/null; then qvm-remove -f "$q" 2>&1 | tail -1; fi
done
echo "=== remaining e2e-f2f qubes"; qvm-ls --raw-data --fields NAME | grep "^$P" || echo NONE
echo "=== package"; rpm -q qubes-core-dom0; rpm -V qubes-core-dom0 | grep -v -e __pycache__ -e /var/run/qubes || echo "rpm -V clean"
echo "=== qubesd"; systemctl is-active qubesd
echo "=== xl list"; xl list | grep -c "$P" || true
echo CLEANUP-DONE
