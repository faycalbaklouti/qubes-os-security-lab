#!/bin/bash
# Reboot a lab's dom0 and unlock it again: reboot-lab.sh <lab>
set -u
LAB=${1:?lab}; VM=/srv/e2e/$LAB/vm; B=/srv/qubes-lab/runs/EXP-U25/bin
OFF=$(stat -c %s "$VM/com1-boot.log")
echo "reboot $LAB at $(date -u +%FT%TZ), com1 offset $OFF"
echo 'sync; systemctl reboot' | timeout 40 "$B/d0.py" "$LAB" 20 - >/dev/null 2>&1
VMDIR="$VM" LOG_OFFSET="$OFF" BOOT_TIMEOUT="${BOOT_TIMEOUT:-1800}" python3 "$B/unlock-wait.py"
