#!/bin/bash
# prestart.sh LABEL: salt_call() fails after creating the management DispVM and before starting it.
# Real dom0 and qubesd; the failure itself is injected by prestart.py.
. /root/completion-20261212/EXP-U17-REV2/lib.sh
ARM=$1
echo "=== PRESTART $ARM: a failure between creating and starting the management DispVM (simulated) ==="
hdr
remove_stale_mgmt_dispvm $PLAIN
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "cat $L/prestart.py"
M=$(now)
run_cmd "python3 $L/prestart.py $PLAIN"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'disp-mgmt' | head -20"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
echo SCRIPT_DONE prestart-$ARM
