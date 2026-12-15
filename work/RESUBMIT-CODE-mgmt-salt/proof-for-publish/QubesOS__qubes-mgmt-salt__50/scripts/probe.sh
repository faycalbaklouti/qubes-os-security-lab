#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1
D=disp-mgmt-$PLAIN
echo "=== PROBE $ARM: salt_call() called directly, with qubesctl's signal handlers, and interrupted 0.3 s after qubesd logs the DispVM's start; which exception leaves salt_call()? ==="
echo "This is a harness around the installed qubessalt module, not a qubesctl run."
hdr
rpm -q qubes-mgmt-salt-admin-tools qubes-core-dom0
run_cmd "cat $L/probe.py"
run_cmd "qvm-start --skip-if-running $PLAIN"
run_cmd "$ls_mgmt"
M=$(now)
python3 $L/probe.py $PLAIN > $L/logs/probe-$ARM.out 2>&1 &
QPID=$!
for i in $(seq 1 2400); do
  journalctl --since "$M" --no-pager -o cat | grep -q -E "vm\.$D: Starting qube" && break
  sleep 0.1
done
sleep 0.3
echo "sending SIGINT to the python process at $(date '+%H:%M:%S.%N' | cut -c1-12)"
kill -INT $QPID
for i in $(seq 1 120); do kill -0 $QPID 2>/dev/null || break; sleep 1; done
if kill -0 $QPID 2>/dev/null; then
  echo "the process is still running 120 s after the signal; ending it with SIGKILL"
  kill -KILL $QPID
fi
wait $QPID
RC=$?
echo "process ended at $(date '+%H:%M:%S.%N' | cut -c1-12)"
echo "\$ python3 $L/probe.py $PLAIN   (interrupted)"
grep -v -E 'DeprecationWarning|codecs\.open|resource_tracker|warnings\.warn' $L/logs/probe-$ARM.out
echo "[exit $RC]"
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'disp-mgmt-$PFX' | grep -v appmenus | head -20"
run_cmd "$ls_mgmt; qvm-prefs $D auto_cleanup; $policy"
if qvm-check -q $D 2>/dev/null; then
  echo "--- remove what is left"
  run_cmd "qvm-kill $D; sleep 5; qvm-check -q $D && qvm-remove --force $D; qvm-ls --raw-list | grep -c -x $D"
fi
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE probe-$ARM
