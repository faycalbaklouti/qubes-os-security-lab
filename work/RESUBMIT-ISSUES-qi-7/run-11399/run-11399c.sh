#!/bin/bash
set -u
W=e2e-qi7-w
P=e2e-qi7-p
G=e2e-qi7-g
POL=/etc/qubes/policy.d/25-e2e-qi7.policy
LOG=/var/log/qubes/qrexec.$W.log
exec 9>/root/e2e/LOCK
flock -w 900 9 || { echo "lock timeout"; exit 1; }
T=$(mktemp -d /root/qi7-11399c.XXXXXX)
cleanup() {
  rm -f "$POL"
  for v in $W $P $G; do qvm-kill "$v" >/dev/null 2>&1; qvm-remove -f "$v" >/dev/null 2>&1; done
  rm -rf "$T"
  echo "== cleanup: $(qvm-ls --raw-list | grep -c '^e2e-qi7-') test qubes left; policy file $([ -e "$POL" ] && echo PRESENT || echo removed); rpm -V qubes-core-qrexec-dom0: $(rpm -V qubes-core-qrexec-dom0 >/dev/null && echo clean || echo CHANGED)"
}
trap cleanup EXIT
runp() { echo "\$ $1"; bash -c "$1" 2>&1; echo "[exit $?]"; }
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
cat /etc/qubes-release
rpm -q qubes-core-qrexec-dom0 qubes-core-dom0
rpm -V qubes-core-qrexec-dom0 && echo "rpm -V qubes-core-qrexec-dom0: clean"
echo "KSM run in dom0: $(cat /sys/kernel/mm/ksm/run)"
echo "== 1. three qubes: the caller, the target named in the rule, and a stand-in for the GUI domain"
runp "qvm-create --class AppVM --label red --prop netvm= $W"
runp "qvm-create --class AppVM --label red --prop netvm= $P"
runp "qvm-create --class AppVM --label red --prop netvm= $G"
echo "== 2. the ask rule"
runp "printf 'test.Ask * $W $P ask\ntest.Echo * $W $P allow\n' > $POL"
if command -v qubes-policy-lint >/dev/null; then
  qubes-policy-lint "$POL" || { echo "policy file rejected by qubes-policy-lint"; exit 1; }
  echo "qubes-policy-lint: ok"
fi
echo "== 2b. the service of the later call, in the target qube"
runp "printf '#!/bin/sh\necho ok\n' | qvm-run -u root --pass-io $P 'cat > /etc/qubes-rpc/test.Echo && chmod +x /etc/qubes-rpc/test.Echo'"
echo "== 3. the stand-in: its policy.Ask service only sleeps, so the call stays pending and no prompt appears"
runp "printf '#!/bin/sh\nexec sleep 900\n' | qvm-run -u root --pass-io $G 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/policy.Ask && chmod +x /usr/local/etc/qubes-rpc/policy.Ask'"
runp "qvm-prefs $W guivm $G"
runp "qvm-start $W"
runp "qvm-run --pass-io $W 'echo guest ready'"
before=$(wc -l < "$LOG")
echo "daemon log $LOG has $before lines before the call"
d=$(pgrep -o -f "^/usr/sbin/qrexec-daemon .* $W ")
echo "daemon pid $d, children before the call:"
ps -o pid=,etimes=,args= --ppid "$d" | cut -c1-140
echo "== 4. the call, started in the background"
echo "\$ qvm-run --pass-io $W 'timeout 60 qrexec-client-vm $P test.Ask </dev/null; echo exit=\$?' &"
qvm-run --pass-io $W "timeout 60 qrexec-client-vm $P test.Ask </dev/null; echo exit=\$?" > "$T/call.out" 2>&1 &
call=$!
start=$(date +%s)
h=""
for i in $(seq 1 40); do
  for c in $(pgrep -P "$d"); do
    if pgrep -P "$c" -f 'policy.Ask' >/dev/null; then h=$c; fi
  done
  [ -n "$h" ] && break
  sleep 1
done
echo "== 5. the handler found $(( $(date +%s) - start )) s after the start: a child of the caller's daemon that runs a policy.Ask call"
ps -o pid=,ppid=,etimes=,args= --ppid "$d" | cut -c1-140
ps -o pid=,ppid=,etimes=,args= --ppid "$h" | cut -c1-140
echo "== 6. kill that handler"
runp "sudo kill -9 $h"
wait $call
echo "the call returned after $(( $(date +%s) - start )) s and printed:"
sed 's/^/  /' "$T/call.out"
echo "== 7. lines added to the daemon log since the call started"
tail -n +$((before + 1)) "$LOG" > "$T/added.log"
echo "$(wc -l < "$T/added.log") lines added; lines that mention the handler, a signal or a socket: $(grep -c -E 'andler|signal|SOCKET|killed' "$T/added.log")"
grep -E 'andler|signal|SOCKET|killed' "$T/added.log" | sed 's/^/  /'
echo "== 8. a later call from the same qube, allowed by the second rule"
runp "qvm-run --pass-io $W 'qrexec-client-vm $P test.Echo; echo exit=\$?'"
echo "== done $(date -u +%FT%TZ)"
