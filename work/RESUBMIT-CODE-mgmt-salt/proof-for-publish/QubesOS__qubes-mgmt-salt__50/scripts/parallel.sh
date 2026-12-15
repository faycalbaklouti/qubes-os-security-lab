#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
echo "=== PARALLEL $ARM: $SP1 and $SP2 at once; both map to $(echo "disp-mgmt-$SP1" | cut -c1-31) ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "$ls_mgmt"
M=$(now)
run_cmd "qubesctl --skip-dom0 --max-concurrency 2 --targets=$SP1,$SP2 --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube|Removing volume private)|already exists'"
run_cmd "journalctl --since '$M' --no-pager -o cat | grep -E 'qubes\.(VMRootShell|VMShell|Filecopy).*$PFX' | head -20"
run_cmd "$ls_mgmt; $policy"
echo "--- one after the other"
run_cmd "qubesctl --skip-dom0 --max-concurrency 1 --targets=$SP1,$SP2 --show-output test.ping"
run_cmd "$ls_mgmt; $policy"
run_cmd "qvm-shutdown --wait $SP1 $SP2"
echo SCRIPT_DONE parallel-$ARM
