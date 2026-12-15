#!/bin/bash
# reqrefused.sh LABEL: the target can't start (QubesOS/qubes-issues#10243, second error)
. /root/completion-20261212/EXP-U17-REV2/lib.sh
ARM=$1
echo "=== REQREFUSED $ARM: the target qube can't start for lack of memory ==="
hdr
remove_stale_mgmt_dispvm $PLAIN
rpm -q qubes-mgmt-salt-admin-tools
OLDMEM=$(qvm-prefs $PLAIN memory); OLDMAX=$(qvm-prefs $PLAIN maxmem)
run_cmd "qvm-shutdown --wait $PLAIN"
run_cmd "qvm-prefs $PLAIN maxmem 60000 && qvm-prefs $PLAIN memory 60000"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "journalctl --since '$M' --no-pager -o cat | grep -E 'VMRootShell|emory' | head -20"
run_cmd "qvm-ls --raw-list | grep '^disp-mgmt-'"
run_cmd "qvm-prefs $PLAIN memory $OLDMEM && qvm-prefs $PLAIN maxmem $OLDMAX && echo restored: memory=\$(qvm-prefs $PLAIN memory) maxmem=\$(qvm-prefs $PLAIN maxmem)"
echo SCRIPT_DONE reqrefused-$ARM
