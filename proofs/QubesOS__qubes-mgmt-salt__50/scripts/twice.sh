#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
echo "=== TWICE $ARM: three salt_call() calls for the running qube $PLAIN, each with a new qubesadmin.Qubes() as in qubesctl's workers, with no delay between them ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "cat $L/twice.py"
run_cmd "qvm-start --skip-if-running $PLAIN"
M=$(now)
run_cmd "python3 $L/twice.py $PLAIN"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube|Removing volume private)'"
run_cmd "$ls_mgmt; $policy"
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE twice-$ARM
