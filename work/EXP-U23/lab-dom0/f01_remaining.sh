#!/bin/bash
# EXP-U23 finding 01: remaining arms (Arm 2 patched + 2 regressions + Arm 3 stock-reverted).
set -u
D=/root/completion-20261212/EXP-U23
cd "$D" || exit 1
S=./paranoid_e2e.sh
rm -f f01/DONE
echo "=== f01_remaining start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ==="

# 1. Setup regression backup (contains its own dvm template e2e-u23-bkdvm)
$S setup-reg

# 2. Swap in committed fix and run ARM 2 + both regressions
$S swap-patched
$S restore patched
$S restore-reg patched
$S normal-restore patched

# 3. Revert to stock (rpm -V clean) and run ARM 3 (proves bug returns on revert)
$S swap-stock
$S restore stock-reverted

# 4. Cleanup throwaway restored qubes
for v in e2e-u23-bk1 e2e-u23-bk2 e2e-u23-bkdvm; do
  qvm-check -q "$v" 2>/dev/null && qvm-remove -f "$v" || true
done
echo "=== f01_remaining end $(date -u +%FT%TZ) ==="
date -u > f01/DONE
