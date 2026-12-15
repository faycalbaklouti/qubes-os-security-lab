#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1; WHERE=$2
D=disp-mgmt-$PLAIN
case "$WHERE" in
  configure) WHAT="while it sets the DispVM's features, right after creating it" ;;
  policy) WHAT="when it adds the qrexec rules, after configuring the DispVM and before starting it" ;;
esac
echo "=== PRESTART $ARM ($WHERE): salt_call() fails $WHAT (injected), then a normal run ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "cat $L/prestart.py"
run_cmd "$ls_mgmt"
M=$(now)
run_cmd "python3 $L/prestart.py $PLAIN $WHERE"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'disp-mgmt-$PFX' | grep -v appmenus | head -20"
run_cmd "$ls_mgmt; qvm-prefs $D auto_cleanup; $policy"
echo "--- a normal run afterwards"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "$ls_mgmt; $policy"
if qvm-check -q $D 2>/dev/null; then
  echo "--- remove what is left"
  run_cmd "qvm-kill $D; sleep 5; qvm-check -q $D && qvm-remove --force $D; qvm-ls --raw-list | grep -c -x $D"
fi
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE prestart-$ARM-$WHERE
