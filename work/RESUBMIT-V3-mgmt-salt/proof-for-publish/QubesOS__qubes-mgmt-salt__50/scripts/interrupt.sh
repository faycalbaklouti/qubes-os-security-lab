#!/bin/bash
. "$(dirname "$0")/lib.sh"
ARM=$1; WHEN=$2
D=disp-mgmt-$PLAIN
echo "=== INTERRUPT $ARM ($WHEN): Ctrl-C on qubesctl $WHEN, then a normal run ==="
hdr
rpm -q qubes-mgmt-salt-admin-tools qubes-core-dom0
run_cmd "qvm-start --skip-if-running $PLAIN"
run_cmd "$ls_mgmt"
M=$(now)
setsid qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping > $L/logs/interrupt-$ARM-$WHEN.out 2>&1 &
QPID=$!
case "$WHEN" in
  while-the-DispVM-is-created) PAT="vm\.$D: Creating directory"; DELAY=0 ;;
  while-the-DispVM-starts) PAT="vm\.$D: Starting qube"; DELAY=0.3 ;;
  while-salt-runs) PAT="qubes\.VMRootShell\+?: $D -> $PLAIN"; DELAY=1 ;;
esac
for i in $(seq 1 2400); do
  journalctl --since "$M" --no-pager -o cat | grep -q -E "$PAT" && break
  sleep 0.1
done
sleep $DELAY
echo "sending SIGINT to the qubesctl process group at $(date '+%H:%M:%S.%N' | cut -c1-12)"
kill -INT -- -$QPID
for i in $(seq 1 90); do kill -0 $QPID 2>/dev/null || break; sleep 1; done
if kill -0 $QPID 2>/dev/null; then
  echo "qubesctl is still running 90 s after the signal; its threads and children:"
  ps -L -o tid,stat,wchan:32,comm -p $QPID; pgrep -a -P $QPID
  echo "ending it with SIGKILL at $(date '+%H:%M:%S')"
  kill -KILL $QPID
fi
wait $QPID
RC=$?
echo "\$ qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping   (interrupted)"
cat $L/logs/interrupt-$ARM-$WHEN.out
echo "[exit $RC]"
sleep 40
run_cmd "journalctl -u qubesd --since '$M' --no-pager -o cat | grep -E 'disp-mgmt-$PFX' | grep -v appmenus | head -20"
run_cmd "$ls_mgmt; qvm-prefs $D auto_cleanup; $policy"
echo "--- a normal run afterwards"
run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
run_cmd "$ls_mgmt; $policy"
if qvm-check -q $D 2>/dev/null; then
  echo "--- remove what is left, and run once more"
  run_cmd "qvm-kill $D; sleep 5; qvm-check -q $D && qvm-remove --force $D; qvm-ls --raw-list | grep -c -x $D"
  run_cmd "qubesctl --skip-dom0 --targets=$PLAIN --show-output test.ping"
  run_cmd "$ls_mgmt; $policy"
fi
run_cmd "qvm-shutdown --wait $PLAIN"
echo SCRIPT_DONE interrupt-$ARM-$WHEN
