#!/bin/bash
# qubes-issues#11399: the steps of the issue body (round 4 draft), run as written on a stock R4.3.2 dom0.
# Change against run-11399-2.sh: step 5 lists the daemon's children once, and step 6 kills
# exactly the one PID of that list (no second pgrep), and prints it.
# Throwaway qubes: W is the caller, P the target named in the rule, G the qube that W uses as its guivm.
set -u
W=e2e-qi7-w
P=e2e-qi7-p
G=e2e-qi7-g
POL=/etc/qubes/policy.d/25-e2e-qi7.policy
LOG=/var/log/qubes/qrexec.$W.log
NOISE='notification-proxy-server|notifcation daemon|RUST_BACKTRACE'
exec 9>/root/e2e/LOCK
flock -w 1500 9 || { echo "lock timeout"; exit 1; }
T=$(mktemp -d /root/qi7-11399.XXXXXX)
cleanup() {
  rm -f "$POL"
  for v in $W $P $G; do qvm-kill "$v" >/dev/null 2>&1; qvm-remove -f "$v" >/dev/null 2>&1; done
  rm -rf "$T"
  echo "== cleanup: $(qvm-ls --raw-list | grep -c '^e2e-qi7-') test qubes left; policy file $([ -e "$POL" ] && echo PRESENT || echo removed); rpm -V qubes-core-qrexec-dom0: $(rpm -V qubes-core-qrexec-dom0 >/dev/null && echo clean || echo CHANGED)"
}
trap cleanup EXIT
runp() { echo "\$ $1"; bash -c "$1" 2>&1; rc=$?; [ "$rc" = 0 ] || echo "[exit $rc]"; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q qubes-core-qrexec-dom0 qubes-core-dom0
rpm -V qubes-core-qrexec-dom0 && echo "rpm -V qubes-core-qrexec-dom0: clean"
echo "KSM run in dom0: $(cat /sys/kernel/mm/ksm/run)"
echo "default rules for the call of step 7:"
grep -h '^qubes.GetDate' /etc/qubes/policy.d/*.policy

echo "== step 1: three app qubes, the caller started"
runp "qvm-create --class AppVM --label red --prop netvm= $W"
runp "qvm-create --class AppVM --label red --prop netvm= $P"
runp "qvm-create --class AppVM --label red --prop netvm= $G"
runp "qvm-start $W"
echo "== step 2: the caller's ask calls stay pending, because its guivm is a qube whose policy.Ask service only sleeps"
runp "printf '#!/bin/sh\nexec sleep 900\n' | qvm-run -u root --pass-io $G 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/policy.Ask && chmod +x /usr/local/etc/qubes-rpc/policy.Ask'"
runp "qvm-prefs $W guivm $G"
echo "== step 3: the ask rule"
runp "echo 'test.Ask * $W $P ask' > $POL"
if command -v qubes-policy-lint >/dev/null; then
  qubes-policy-lint "$POL" || { echo "policy file rejected by qubes-policy-lint"; exit 1; }
  echo "(qubes-policy-lint: ok)"
fi
echo "== step 4: wait 30 seconds, then start the call in the background"
sleep 30
before=$(wc -l < "$LOG")
since=$(date '+%Y-%m-%d %H:%M:%S')
d=$(pgrep -o -f "^/usr/sbin/qrexec-daemon .* $W ")
echo "(the caller's qrexec-daemon: pid $d; its children right before the call: $(pgrep -c -P "$d"))"
echo "\$ qvm-run --pass-io $W 'timeout 60 qrexec-client-vm $P test.Ask </dev/null; echo exit=\$?' &"
qvm-run --pass-io $W "timeout 60 qrexec-client-vm $P test.Ask </dev/null; echo exit=\$?" > "$T/call.out" 2>&1 &
call=$!
start=$(date +%s)
sleep 5

echo "== step 5, five seconds later: list the children of the caller's qrexec-daemon (pid, seconds alive, command)"
echo "\$ d=\$(pgrep -o -f '^/usr/sbin/qrexec-daemon .* $W ')"
echo "\$ ps -o pid=,etimes=,args= --ppid \"\$d\""
list=$(ps -o pid=,etimes=,args= --ppid "$d")
printf '%s\n' "$list" | cut -c1-120
n=$(printf '%s\n' "$list" | grep -c .)
if [ "$n" != 1 ]; then
  echo "(the list has $n lines, not 1: stopping without a kill)"
  exit 1
fi
c=$(printf '%s\n' "$list" | awk '{print $1}')
echo "== step 6: the list has one line, so kill that process"
runp "sudo kill -9 $c"
sleep 1
echo "(process $c alive one second after the kill: $([ -e /proc/$c ] && echo yes || echo no); children of the daemon: $(pgrep -c -P "$d"))"
wait $call
echo "(the call of step 4 returned $(( $(date +%s) - start )) s after it started and printed:)"
cat "$T/call.out"

echo "== step 7: another call from the same qube"
runp "qvm-run --pass-io $W 'qrexec-client-vm @default qubes.GetDate; echo exit=\$?'"

echo "== the daemon's log $LOG since step 4"
added=$(tail -n +$((before + 1)) "$LOG" | grep .)
echo "(lines added: $(printf '%s\n' "$added" | grep -c .); of these from the notification proxy, which finds no notification daemon on a dom0 without a desktop session: $(printf '%s\n' "$added" | grep -c -E "$NOISE"))"
echo "(the other added lines:)"
printf '%s\n' "$added" | grep -v -E "$NOISE" | grep . | sed 's/^/  /'
echo "(end of the other added lines)"
echo "== decisions of the policy daemon for the caller since step 4"
journalctl --since "$since" 2>/dev/null | grep qrexec-policy-daemon | grep "$W" | sed 's/^/  /'
echo "(end of decisions)"
echo "== done $(date -u +%FT%TZ)"
