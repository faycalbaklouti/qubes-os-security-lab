#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
D=disp-mgmt-$PLAIN
echo "=== DIES $ARM: the management DispVM is killed while salt runs in it, then a normal run ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools
run_cmd "qvm-start --skip-if-running $PLAIN"
M=$(now)
qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping > $L/logs/dies-$ARM.out 2>&1 &
QPID=$!
for i in $(seq 1 1200); do
  journalctl --since "$M" --no-pager -o cat | grep -q -E "qubes\.VMRootShell\+?: $D -> $PLAIN" && break
  sleep 0.25
done
sleep 1
run_cmd "qvm-ls --raw-data --fields NAME,STATE,CLASS $D; qvm-kill $D"
wait $QPID
RC=$?
echo "\$ qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping   (started before the kill)"
cat $L/logs/dies-$ARM.out
echo "[exit $RC]"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'disp-mgmt-$PFX' | grep -v appmenus | head -20"
run_cmd "$ls_mgmt; $policy"
echo "--- a normal run afterwards"
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "$ls_mgmt; $policy"
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE dies-$ARM
