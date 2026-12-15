#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1; HOW=$2
echo "=== STARTFAIL $ARM ($HOW): the management DispVM can't start, then a second run after the cause is gone ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools qubes-core-dom0
run_cmd "$ls_mgmt"
case "$HOW" in
  unusable-template)
    BREAK="qvm-prefs $MGMT template_for_dispvms False"
    MEND="qvm-prefs $MGMT template_for_dispvms True" ;;
  qrexec-timeout)
    BREAK="qvm-prefs $MGMT qrexec_timeout 3"
    MEND="qvm-prefs --default $MGMT qrexec_timeout; qvm-prefs $MGMT qrexec_timeout" ;;
  no-memory)
    OLDMEM=$(qvm-prefs $MGMT memory); OLDMAX=$(qvm-prefs $MGMT maxmem)
    BREAK="qvm-prefs $MGMT maxmem 60000 && qvm-prefs $MGMT memory 60000"
    MEND="qvm-prefs $MGMT memory $OLDMEM && qvm-prefs $MGMT maxmem $OLDMAX" ;;
esac
run_cmd "$BREAK"
[ "$HOW" = no-memory ] && run_cmd "xl info | grep -E '^(total_memory|free_memory)'"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'disp-mgmt-$PFX' | grep -v appmenus | head -20"
run_cmd "$ls_mgmt; qvm-prefs disp-mgmt-$PLAIN auto_cleanup; $policy"
run_cmd "$MEND"
echo "--- second run"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube)'"
run_cmd "$ls_mgmt; $policy"
if qvm-check -q disp-mgmt-$PLAIN 2>/dev/null; then
  echo "--- remove what is left, so the next step starts clean"
  run_cmd "qvm-kill disp-mgmt-$PLAIN; sleep 5; qvm-check -q disp-mgmt-$PLAIN && qvm-remove --force disp-mgmt-$PLAIN; qvm-ls --raw-list | grep -c -x disp-mgmt-$PLAIN"
fi
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE startfail-$ARM-$HOW
