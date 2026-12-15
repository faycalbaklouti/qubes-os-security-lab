#!/bin/bash
# K1 end-to-end check in dom0: k1_scenario.sh <stock|patched> <template>
# dom0 qrexec-client streams from a qube into a reader that exits after 3 s
# (data still buffered for it), then the qube is killed without sending an
# exit code.  Records whether qrexec-client exits and whether the killed
# domain lingers in xl list.
set -u
L=$1 TPL=$2
D=/root/completion-20261212/EXP-U21
mkdir -p "$D"
VM=e2e-u21-k1
LOG=$D/k1-$L.log
exec > >(tee "$LOG") 2>&1
echo "== K1 scenario label=$L host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 xen-libs
sha256sum /usr/lib64/libqrexec-utils.so.* /usr/bin/qrexec-client
qvm-check -q "$VM" 2>/dev/null || qvm-create --class AppVM --template "$TPL" --label red "$VM"
qvm-prefs "$VM" memory 600 >/dev/null; qvm-prefs "$VM" maxmem 600 >/dev/null; qvm-prefs "$VM" vcpus 1 >/dev/null
qvm-prefs "$VM" netvm '' >/dev/null
qvm-start --skip-if-running "$VM"
qvm-run -p "$VM" 'echo vm-ready; uname -r'
echo "domid=$(xl domid "$VM")"
rm -f "$D/k1-$L.rc"
( qrexec-client -d "$VM" 'user:cat /dev/zero' < /dev/null; echo "qrexec-client exit status $?" > "$D/k1-$L.rc" ) | (sleep 3; exit 0) &
sleep 1
QPID=$(pgrep -n -f "qrexec-client -d $VM user:cat /dev/zero")
echo "qrexec-client pid=$QPID"
sleep 5
echo "t=6s: reader gone; qrexec-client fds:"; ls -l "/proc/$QPID/fd" 2>/dev/null | awk '{print $9, $10, $11}' | head -8
echo "killing $VM at $(date -u +%T)"
qvm-kill "$VM"
t0=$(date +%s)
for i in $(seq 1 60); do kill -0 "$QPID" 2>/dev/null || break; sleep 1; done
t1=$(date +%s)
if kill -0 "$QPID" 2>/dev/null; then
  echo "RESULT: qrexec-client STILL RUNNING $((t1 - t0)) s after the qube was killed"
  ps -o pid,stat,etime,wchan:24,cmd -p "$QPID"
  echo "syscall: $(cat /proc/$QPID/syscall 2>/dev/null)  (271 = ppoll on x86_64)"
  echo "xl list entries named (null):"; xl list | grep -F '(null)' || echo "  none"
  kill "$QPID"; sleep 3
  echo "after killing qrexec-client by hand:"; xl list | grep -F '(null)' || echo "  no (null) domain left"
else
  echo "RESULT: qrexec-client exited $((t1 - t0)) s after the qube was killed"
  sleep 1; cat "$D/k1-$L.rc" 2>/dev/null
  echo "xl list entries named (null):"; xl list | grep -F '(null)' || echo "  none"
fi
journalctl --since "-2min" --no-pager 2>/dev/null | grep -E 'qrexec-client\[' | tail -5
echo "== end $(date -u +%FT%TZ)"
