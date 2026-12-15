#!/bin/bash
set -u
LAB=${1:?lab}; VM=/srv/e2e/$LAB/vm; B=/srv/qubes-lab/runs/EXP-U25-ver/bin
OFF=$(stat -c %s "$VM/com1-boot.log" 2>/dev/null || echo 0)
echo "reboot $LAB at $(date -u +%FT%TZ), com1 offset $OFF"
echo 'sync; systemctl reboot' | timeout 40 "$B/d0.py" "$LAB" 20 - >/dev/null 2>&1 || true
VMDIR="$VM" LOG_OFFSET="$OFF" BOOT_TIMEOUT="${BOOT_TIMEOUT:-1500}" python3 "$B/unlock-wait.py"
