#!/bin/bash
# One run: restore the backup in paranoid mode, then create a disposable from the restored template.
. /root/sriov-test/lib.sh
ARM=${1:?usage: 03-run.sh <name> [start]  (start also boots the disposable and lists its PCI devices)}
START=${2:-}
exec > >(tee "$LOGS/run-$ARM.log") 2>&1
ids
BACKUP=/home/user/backup/$(cat "$D/backup-name")

echo "=== [$ARM] 1. restore the backup in paranoid mode"
qvm-check -q "$TPL" 2>/dev/null && run qvm-remove -f "$TPL"
qvm-check -q --running "$STORE" 2>/dev/null || run timeout 600 qvm-start "$STORE"
T0=$(date '+%F %T')
restore_paranoid "$BACKUP"
policy_lines "$T0"
journalctl --since "$T0" --no-pager -o cat | grep -F 'disp-backup-restore -> ' > "$LOGS/run-$ARM-policy-all.log"
echo "### calls that the policy allowed and qubesd then refused, since $T0 (journalctl -u qubesd -o cat)"
journalctl -u qubesd --since "$T0" --no-pager -o cat | grep -i 'permission denied' || echo "(none)"
echo

echo "=== [$ARM] 2. the restored qube, seen from dom0"
run qvm-check "$TPL" || { echo "RESULT[$ARM]: restore failed"; exit 1; }
run qvm-prefs "$TPL" template_for_dispvms
run qvm-features "$TPL" sriov-pool
run qvm-tags "$TPL" list
show_assignments "$TPL"

echo "=== [$ARM] 3. create a disposable from the restored template"
T1=$(date '+%F %T')
if create_disposable; then
  GATE="not hit"
else
  GATE="hit"
  qubesd_lines "$T1" | grep -E '^###|unhandled exception|KeyError|Traceback' | head -20
  echo
  tag_workaround
  T1=$(date '+%F %T')
  create_disposable || { qubesd_lines "$T1"; echo "RESULT[$ARM]: no disposable even after the workaround"; exit 1; }
fi
show_assignments "$DISP"
N=$(assigned_pci_count "$DISP")
grep -h 'SR-IOV' "/var/log/qubes/vm-$DISP.log" 2>/dev/null
journalctl -u qubesd --since "$T1" --no-pager -o short-iso | grep 'SR-IOV'
echo "RESULT[$ARM]: sriov-pool on the restored template: '$(qvm-features "$TPL" sriov-pool 2>/dev/null)'; KeyError of qubes-issues#9963: $GATE; PCI devices assigned to the new disposable: $N"
echo

if [ "$START" = start ] && [ "$N" -gt 0 ]; then
  echo "=== [$ARM] 4. start the disposable and look at its PCI devices from inside"
  for attempt in 1 2 3; do
    if start_disposable "$DISP"; then
      run timeout 300 qvm-run --no-gui -p "$DISP" 'lspci -nn'
      run qvm-pci list "$DISP"
      xl debug-keys Q
      sleep 1
      echo "### Xen's PCI device list (xl debug-keys Q), the two VFs:"
      xl dmesg | grep -E '0000:01:10\.[02] - ' | tail -2
      echo "domain IDs: $DISP=$(xl domid "$DISP"), $DISP-dm=$(xl domid "$DISP-dm" 2>/dev/null)"
      echo
      echo "RESULT[$ARM]: the disposable started with the VF attached (attempt $attempt)"
      break
    fi
    echo "(lab) start attempt $attempt failed"
    qvm-check -q "$DISP" 2>/dev/null && qvm-kill "$DISP" 2>/dev/null
    sleep 5
    [ "$attempt" -lt 3 ] && { create_disposable || break; show_assignments "$DISP"; }
  done
fi

echo "=== [$ARM] cleanup"
if qvm-check -q "$DISP" 2>/dev/null; then
  qvm-check -q --running "$DISP" 2>/dev/null && run qvm-kill "$DISP"
  sleep 3
  qvm-check -q "$DISP" 2>/dev/null && run qvm-remove -f "$DISP"
fi
vf_lines
echo "=== [$ARM] done $(date -u +%FT%TZ)"
