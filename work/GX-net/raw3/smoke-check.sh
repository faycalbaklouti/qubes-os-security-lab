#!/bin/bash
set -euo pipefail
V=$1
L=/root/e2e/GX-net
mkdir -p "$L/smoke"
hostname
cat /proc/sys/kernel/random/boot_id
for Q in e2e-gx-nb e2e-gx-nf; do
	qvm-run -q -p -u root --no-gui "$Q" 'hostname; cat /proc/sys/kernel/random/boot_id; uname -r; dmesg' > "$L/smoke/$V-$Q.log"
	COUNT=$(grep -c -E 'BUG:|WARNING:|Oops|Kernel panic' "$L/smoke/$V-$Q.log" || true)
	echo "$V $Q oops_warning_count=$COUNT"
	test "$COUNT" -eq 0
done
