#!/bin/bash
set -u
L=/root/e2e/exp-u59-ver
{
  echo "## cleanup $(date -u +%FT%TZ) dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
  systemctl is-active exp-u59-ver-run exp-u59-ver-wa 2>&1 | paste -sd' '
  for v in e2e-exp-u59-ver-ws e2e-exp-u59-ver-gw e2e-exp-u59-ver-up e2e-exp-u59-ver-gwt; do
    if qvm-check -q "$v" 2>/dev/null; then
      qvm-shutdown --wait --timeout 90 "$v" 2>/dev/null || qvm-kill "$v" 2>/dev/null
      qvm-remove -f "$v" && echo "removed $v"
    fi
  done
  echo "--- leftovers:"; qvm-ls --raw-list | grep exp-u59-ver || echo ZERO_EXP_U59_VER_QUBES
  echo "--- suspended dm devices:"; dmsetup info -c -o name,attr --noheadings | awk '$2 ~ /s/' | head || true
  echo "--- templates:"; qvm-template list --installed
} > "$L/logs/cleanup.txt" 2>&1
cat "$L/logs/cleanup.txt"
