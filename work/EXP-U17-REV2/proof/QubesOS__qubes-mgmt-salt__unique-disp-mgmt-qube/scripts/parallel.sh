#!/bin/bash
# parallel.sh LABEL: two targets whose names share their first 21 characters, handled at once
. /root/completion-20261212/EXP-U17-REV2/lib.sh
ARM=$1
echo "=== PARALLEL $ARM: $SP1 and $SP2 at once ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
echo "old management DispVM names: $(echo "disp-mgmt-$SP1" | cut -c1-31) and $(echo "disp-mgmt-$SP2" | cut -c1-31)"
M=$(now)
run_cmd "qubesctl --skip-dom0 --max-concurrency 2 --targets=$SP1,$SP2 --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-[^:]*: (Creating directory|Starting qube)|already exists'"
run_cmd "journalctl --since '$M' --no-pager -o cat | grep -E 'qubes\.VMRootShell' | grep sharedprefix | head -20"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
run_cmd "qvm-shutdown --wait $SP1 $SP2"
echo SCRIPT_DONE parallel-$ARM
