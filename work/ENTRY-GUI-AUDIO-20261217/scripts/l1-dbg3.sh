#!/bin/bash
# ENTRY-GUI-AUDIO-20261217, lead L1 debug 3: run guid's qrexec clipboard command
# by hand. Run in dom0 as root under /root/e2e/LOCK; one throwaway qube.
set -u
LANE=ENTRY-GUI-AUDIO-20261217
W=/root/e2e/$LANE
DBG=e2e-ega-dbg
LOG=$W/l1-dbg3.log
exec > >(tee -a "$LOG") 2>&1
ts() { date -u +%Y-%m-%dT%H:%M:%S.%3NZ; }
log() { echo "[$(ts)] $*"; }
cleanup() {
    qvm-check -q "$DBG" 2>/dev/null && { qvm-kill "$DBG" 2>/dev/null; sleep 2; qvm-remove -f "$DBG"; }
    log "e2e-ega-* qubes left: $(qvm-ls --raw-list | grep -c '^e2e-ega-')"
    echo "$(ts) $LANE END: debug qube $DBG removed, no dom0 change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
}
trap cleanup EXIT
echo "$(ts) $LANE START: debug qube $DBG (AppVM, no netvm), qrexec-client clipboard call by hand, no dom0 change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
try() {
    local t0 rc
    t0=$(date +%s.%N)
    timeout 20 "$@" < /dev/null > "$W/dbg3-out.txt" 2> "$W/dbg3-err.txt"
    rc=$?
    log "rc=$rc after $(awk -v a="$(date +%s.%N)" -v b="$t0" 'BEGIN{printf "%.2f", a-b}') s: $*"
    sed 's/^/    stderr: /' "$W/dbg3-err.txt" | head -5
    sed 's/^/    stdout: /' "$W/dbg3-out.txt" | head -3
}

qvm-create --class AppVM --template fedora-44-xfce --label orange --property netvm= "$DBG" || exit 1
qvm-start "$DBG" || exit 1
XID=$(qvm-prefs "$DBG" xid)
log "xid=$XID; qrexec sockets:"
ls -la /var/run/qubes/ | grep -E "qrexec\.($DBG|$XID)( |$)" | sed 's/^/    /'
log "== stock agent"
try /usr/lib/qubes/qrexec-client -T -d "$XID" 'DEFAULT:QUBESRPC qubes.ClipboardCopy'
try /usr/lib/qubes/qrexec-client -T -d "$DBG" 'DEFAULT:QUBESRPC qubes.ClipboardCopy'
try /usr/lib/qubes/qrexec-client -T -d "$DBG" 'DEFAULT:QUBESRPC qubes.ClipboardCopy dom0'
log "== agent with the test shim, flag set"
qvm-run -p -u root "$DBG" 'cat > /usr/local/lib/ega-hang.so && chmod 755 /usr/local/lib/ega-hang.so' < "$W/ega-hang.so"
qvm-run -p -u root "$DBG" 'mkdir -p /run/systemd/system/qubes-qrexec-agent.service.d && printf "[Service]\nEnvironment=LD_PRELOAD=/usr/local/lib/ega-hang.so\n" > /run/systemd/system/qubes-qrexec-agent.service.d/ega.conf && systemctl daemon-reload && systemd-run --on-active=2 systemctl restart qubes-qrexec-agent.service >/dev/null && echo restart_scheduled'
sleep 12
qvm-run -p -u root "$DBG" 'p=$(pgrep -o -x qrexec-agent); echo agent_pid=$p; tr "\0" "\n" < /proc/$p/environ | grep LD_PRELOAD; grep ega-hang /proc/$p/maps | head -1'
qvm-run -p -u root "$DBG" 'nohup sh -c "sleep 2; touch /run/ega-hang" >/dev/null 2>&1 & echo flag_in_2s'
sleep 4
try qvm-run -p -u root "$DBG" 'echo shim-check'
try /usr/lib/qubes/qrexec-client -T -d "$XID" 'DEFAULT:QUBESRPC qubes.ClipboardCopy'
try /usr/lib/qubes/qrexec-client -T -d "$DBG" 'DEFAULT:QUBESRPC qubes.ClipboardCopy'
qvm-run -p -u root "$DBG" 'rm -f /run/ega-hang; echo flag_removed; journalctl -u qubes-qrexec-agent --since "-2min" --no-pager | tail -12'
log "== done"
