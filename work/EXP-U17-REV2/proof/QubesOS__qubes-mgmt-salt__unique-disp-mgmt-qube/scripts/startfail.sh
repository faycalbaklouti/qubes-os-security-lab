#!/bin/bash
# startfail.sh LABEL: the management DispVM can't start (QubesOS/qubes-issues#10243, first error)
. /root/completion-20261212/EXP-U17-REV2/lib.sh
ARM=$1
echo "=== STARTFAIL $ARM: the management DispVM can't start for lack of memory ==="
hdr
remove_stale_mgmt_dispvm $PLAIN
rpm -q qubes-mgmt-salt-admin-tools
OLDMEM=$(qvm-prefs default-mgmt-dvm memory); OLDMAX=$(qvm-prefs default-mgmt-dvm maxmem)
run_cmd "xl info | grep -E 'total_memory|free_memory'"
run_cmd "qvm-prefs default-mgmt-dvm maxmem 60000 && qvm-prefs default-mgmt-dvm memory 60000"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'disp-mgmt|emory' | head -20"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
run_cmd "qvm-prefs default-mgmt-dvm memory $OLDMEM && qvm-prefs default-mgmt-dvm maxmem $OLDMAX && echo restored: memory=\$(qvm-prefs default-mgmt-dvm memory) maxmem=\$(qvm-prefs default-mgmt-dvm maxmem)"
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE startfail-$ARM
