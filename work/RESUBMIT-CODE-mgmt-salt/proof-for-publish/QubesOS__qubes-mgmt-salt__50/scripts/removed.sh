#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
echo "=== REMOVED $ARM: the user removes the restored qube, then runs qubesctl for $TARGET again ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE $RESTORED"
run_cmd "qvm-remove --force $RESTORED"
run_cmd "qvm-shutdown --wait $TARGET; qvm-start $TARGET"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$TARGET --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "qvm-run -p -u root $TARGET 'cat $MARK'"
run_cmd "$ls_mgmt; $policy"
run_cmd "qvm-shutdown --wait $TARGET"
echo SCRIPT_DONE removed-$ARM
