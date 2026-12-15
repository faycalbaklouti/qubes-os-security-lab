#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
D=disp-mgmt-$PLAIN
echo "=== SIGKILL $ARM: qubesctl is killed with SIGKILL while salt runs, so it cannot clean up; then the next runs ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools qubes-core-dom0
run_cmd "qvm-start --skip-if-running $PLAIN"
run_cmd "$ls_mgmt"
M=$(now)
setsid qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping > $L/logs/sigkill-$ARM.out 2>&1 &
QPID=$!
for i in $(seq 1 2400); do
  journalctl --since "$M" --no-pager -o cat | grep -q -E "qubes\.VMRootShell\+?: $D -> $PLAIN" && break
  sleep 0.1
done
sleep 1
echo "sending SIGKILL to the qubesctl process group at $(date '+%H:%M:%S.%N' | cut -c1-12)"
kill -KILL -- -$QPID
wait $QPID
RC=$?
echo "\$ qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping   (killed)"
cat $L/logs/sigkill-$ARM.out
echo "[exit $RC]"
sleep 10
run_cmd "$ls_mgmt; qvm-prefs $D auto_cleanup; $policy"
echo "--- the next run"
M=$(now)
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'vm\.disp-mgmt-$PFX[^:]*: (Creating directory|Starting qube|Removing volume private)'"
run_cmd "$ls_mgmt; $policy"
if qvm-check -q $D 2>/dev/null; then
  echo "--- the user kills the leftover DispVM, then runs again"
  run_cmd "qvm-kill $D; sleep 5; qvm-ls --raw-list | grep -c -x $D"
  run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
  run_cmd "$ls_mgmt; $policy"
fi
echo "--- rules the killed run left in the policy file are removed here with qubesctl's own function, so the next step starts clean"
for i in 1 2 3 4; do
  grep -q " $D $PLAIN " /run/qubes/policy.d/30-qubesctl-salt.policy 2>/dev/null || break
  python3 -c "import sys, qubessalt; qubessalt.qrexec_policy(sys.argv[1], sys.argv[2], False)" $D $PLAIN
done
run_cmd "$policy"
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE sigkill-$ARM
