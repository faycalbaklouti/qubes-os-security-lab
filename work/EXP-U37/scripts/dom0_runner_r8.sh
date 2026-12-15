#!/bin/bash
set -uo pipefail
exec </dev/null
exec > >(tee -a /root/exp-u37/audit-and-verify-r8.log) 2>&1
echo "=== START R8 f06 $(date -u +%Y-%m-%dT%H:%M:%SZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ==="
qvm-features dom0 preload-dispvm-max 0 || true
timeout 3000 python3 /root/exp-u37/u37_verify_patches.py f06 || echo "VERIFY_FAILED: f06 rc=$?"
qvm-kill sd-app 2>/dev/null || true
qvm-features dom0 preload-dispvm-max 1 || true
echo "=== R8 DONE $(date -u +%Y-%m-%dT%H:%M:%SZ) ==="
