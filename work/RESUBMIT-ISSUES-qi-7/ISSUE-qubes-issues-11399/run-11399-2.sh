#!/bin/bash
# qubes-issues#11399: the steps of the issue, run as written on a stock R4.3.2 dom0.
# Throwaway qubes: W is the caller ("work"), P the target named in the rule ("personal"),
# G the qube that W uses as its GUI domain ("ui").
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
kids() { ps -o pid=,etimes=,args= --ppid "$1" | cut -c1-120; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q qubes-core-qrexec-dom0 qubes-core-dom0
rpm -V qubes-core-qrexec-dom0 && echo "rpm -V qubes-core-qrexec-dom0: clean"
echo "KSM run in dom0: $(cat /sys/kernel/mm/ksm/run)"
echo "default rules for the call of step 6:"
grep -h '^qubes.GetDate' /etc/qubes/policy.d/*.policy

echo "== step 1: three app qubes, the caller started"
runp "qvm-create --class AppVM --label red --prop netvm= $W"
runp "qvm-create --class AppVM --label red --prop netvm= $P"
runp "qvm-create --class AppVM --label red --prop netvm= $G"
runp "qvm-start $W"
echo "== step 2: ask calls of the caller stay pending, because its GUI domain is a qube whose policy.Ask service only sleeps"
runp "printf '#!/bin/sh\nexec sleep 900\n' | qvm-run -u root --pass-io $G 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/policy.Ask && chmod +x /usr/local/etc/qubes-rpc/policy.Ask'"
runp "qvm-prefs $W guivm $G"
echo "== step 3: the ask rule"
runp "echo 'test.Ask * $W $P ask' > $POL"
if command -v qubes-policy-lint >/dev/null; then
  qubes-policy-lint "$POL" || { echo "policy file rejected by qubes-policy-lint"; exit 1; }
  echo "(qubes-policy-lint: ok)"
fi
sleep 30
echo "(waited 30 s so that the caller has finished starting)"
before=$(wc -l < "$LOG")
since=$(date '+%Y-%m-%d %H:%M:%S')

echo "== step 4: the call, in the background"
echo "\$ qvm-run --pass-io $W 'timeout 60 qrexec-client-vm $P test.Ask </dev/null; echo exit=\$?' &"
qvm-run --pass-io $W "timeout 60 qrexec-client-vm $P test.Ask </dev/null; echo exit=\$?" > "$T/call.out" 2>&1 &
call=$!
start=$(date +%s)
sleep 5

echo "== step 5, five seconds later: kill the process that the caller's qrexec-daemon forked for this call"
d=$(pgrep -o -f "^/usr/sbin/qrexec-daemon .* $W ")
echo "(daemon pid $d; its children before the kill, as pid, seconds alive, command:)"
kids "$d"
echo "(newest child: $(pgrep -n -P "$d"))"
runp "sudo kill -9 \"\$(pgrep -n -P \"\$(pgrep -o -f '^/usr/sbin/qrexec-daemon .* $W ')\")\""
sleep 1
echo "(children of the daemon one second after the kill: $(pgrep -c -P "$d"))"
kids "$d"
wait $call
echo "(the call of step 4 returned $(( $(date +%s) - start )) s after it started and printed:)"
cat "$T/call.out"

echo "== step 6: another call from the same qube"
runp "qvm-run --pass-io $W 'qrexec-client-vm @default qubes.GetDate; echo exit=\$?'"

echo "== the daemon's log $LOG since step 4"
added=$(tail -n +$((before + 1)) "$LOG" | grep .)
echo "(lines added: $(printf '%s\n' "$added" | grep -c .); of these from the notification proxy, which finds no notification daemon on a dom0 without a desktop session: $(printf '%s\n' "$added" | grep -c -E "$NOISE"))"
echo "(the other added lines:)"
printf '%s\n' "$added" | grep -v -E "$NOISE" | sed 's/^/  /'
echo "(end of the other added lines)"
echo "== decisions of the policy daemon for the caller since step 4"
journalctl --since "$since" 2>/dev/null | grep qrexec-policy-daemon | grep "$W" | sed 's/^/  /'
echo "(end of decisions)"
echo "== done $(date -u +%FT%TZ)"
