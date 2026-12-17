#!/bin/bash
# ENTRY-GUI-AUDIO-20261217, lead L1, run in dom0 as root under /root/e2e/LOCK.
# Throwaway qubes only; no dom0 file is changed.
set -u
LANE=ENTRY-GUI-AUDIO-20261217
W=/root/e2e/$LANE
ATK=e2e-ega-atk
VIC=e2e-ega-vic
export DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0
LOG=$W/l1-live.log
exec > >(tee -a "$LOG") 2>&1

ts() { date -u +%Y-%m-%dT%H:%M:%S.%3NZ; }
log() { echo "[$(ts)] $*"; }
BOOT=$(cat /proc/sys/kernel/random/boot_id)
asuser() { runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus "$@"; }
SESSION=$(loginctl list-sessions --no-legend | awk '$3 == "user" && $4 == "seat0" {print $1; exit}')
POKE_PID=

cleanup() {
    log "== cleanup"
    [ -n "$POKE_PID" ] && kill "$POKE_PID" 2>/dev/null
    if [ "${WAS_LOCKED:-no}" = yes ]; then
        asuser timeout 10 xfce4-screensaver-command --lock
        sleep 2
        log "screen locked again: $(asuser timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)"
    fi
    for q in "$ATK" "$VIC"; do
        if qvm-check -q "$q" 2>/dev/null; then
            qvm-kill "$q" 2>/dev/null
            sleep 2
            qvm-remove -f "$q"
        fi
    done
    log "e2e-ega-* qubes left: $(qvm-ls --raw-list 2>/dev/null | grep -c '^e2e-ega-')"
    echo "$(ts) $LANE END: throwaway qubes $ATK $VIC removed, no dom0 change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
}
trap cleanup EXIT

LOCKINO=$(stat -c %i /run/qubes/appviewer.lock)
show_locks() {
    log "flock entries on /run/qubes/appviewer.lock (inode $LOCKINO):"
    grep -E ":$LOCKINO " /proc/locks | sed 's/^/    /'
}
guid_pid() { pgrep -f "^/usr/bin/qubes-guid .*-N $1 " | head -1; }
show_guid() {
    local p
    p=$(guid_pid "$1")
    log "guid of $1: pid=$p wchan=$(cat /proc/$p/wchan 2>/dev/null) children: $(pgrep -a -P "$p" | tr '\n' ';')"
}
wait_win() { python3 "$W/lswin.py" wait "$1" "$2" "$3"; }
elapsed() { awk -v now="$(date +%s.%N)" -v then="$1" 'BEGIN { printf "%.2f", now - then }'; }
list_win() { python3 "$W/lswin.py" list "$1"; }
press_copy() {
    python3 "$W/keylisten.py" "$1" 4 > "$W/keys-$2.txt" 2>&1 &
    local lp=$!
    sleep 0.5
    asuser timeout 15 xdotool windowactivate --sync "$1"
    sleep 1
    log "focused window: $(printf '0x%x' "$(xdotool getwindowfocus)")"
    asuser timeout 5 xdotool key --clearmodifiers ctrl+shift+c
    log "sent Ctrl+Shift+C"
    wait "$lp"
    log "key events on $1 seen by an independent listener:"
    grep -E 'KeyPress|KeyRelease' "$W/keys-$2.txt" | sed 's/^/    /'
}

log "host=$(hostname) boot_id=$BOOT ksm_run=$(cat /sys/kernel/mm/ksm/run)"
rpm -q qubes-gui-daemon qubes-gui-dom0 qubes-core-dom0 qubes-core-admin-client \
    qubes-core-qrexec-dom0 xfwm4 | sed 's/^/  /'
echo "$(ts) $LANE START: throwaway qubes $ATK (StandaloneVM) and $VIC (AppVM) from fedora-44-xfce, no netvm; GUI clipboard lock test with xdotool on :0; screen unlocked through logind for the test and locked again at the end; no dom0 change (boot_id $BOOT)" >> /root/e2e/SWAP.log
log "session $SESSION screensaver: $(asuser timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)"
if asuser timeout 5 xfce4-screensaver-command --query 2>&1 | grep -q 'is active'; then
    WAS_LOCKED=yes
    loginctl unlock-session "$SESSION"
    sleep 3
    log "after loginctl unlock-session: $(asuser timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)"
fi
( while :; do asuser xfce4-screensaver-command --poke >/dev/null 2>&1; sleep 15; done ) &
POKE_PID=$!

log "== A: create throwaway qubes"
qvm-create --class StandaloneVM --template fedora-44-xfce --label red \
    --property netvm= "$ATK" || exit 1
qvm-create --class AppVM --template fedora-44-xfce --label green \
    --property netvm= "$VIC" || exit 1
log "$ATK before the request: rpc-clipboard='$(qvm-features "$ATK" rpc-clipboard 2>&1)' maxmem=$(qvm-prefs "$ATK" maxmem)"

log "== B: the qube asks for rpc-clipboard itself (qubes.FeaturesRequest from inside $ATK)"
SINCE=$(date '+%Y-%m-%d %H:%M:%S')
qvm-start "$ATK" || exit 1
log "install the qube-side test shim in $ATK first (it holds qrexec exit codes while /run/ega-hang exists); loaded by the agent at the next boot"
qvm-run -p -u root "$ATK" 'cat > /usr/local/lib/ega-hang.so && chmod 755 /usr/local/lib/ega-hang.so && sha256sum /usr/local/lib/ega-hang.so' < "$W/ega-hang.so"
qvm-run -p -u root "$ATK" 'mkdir -p /etc/systemd/system/qubes-qrexec-agent.service.d && printf "[Service]\nEnvironment=LD_PRELOAD=/usr/local/lib/ega-hang.so\n" > /etc/systemd/system/qubes-qrexec-agent.service.d/ega.conf && echo dropin_written'
qvm-run -p -u root "$ATK" 'qvm-features-request os=Windows qrexec=1 && qvm-features-request --commit; echo request_rc=$?'
sleep 3
log "dom0 features of $ATK after the request:"
qvm-features "$ATK" | grep -E '^(os|rpc-clipboard|stubdom-qrexec|audio-model|timezone|no-monitor-layout) ' | sed 's/^/    /'
log "$ATK prefs: maxmem=$(qvm-prefs "$ATK" maxmem) qrexec_timeout=$(qvm-prefs "$ATK" qrexec_timeout)"
log "control: template-based $VIC sends the same request"
qvm-start "$VIC" || exit 1
qvm-run -p -u root "$VIC" 'qvm-features-request os=Windows qrexec=1 && qvm-features-request --commit; echo request_rc=$?'
sleep 3
log "$VIC rpc-clipboard='$(qvm-features "$VIC" rpc-clipboard 2>&1)'"
journalctl -u qubesd --since "$SINCE" --no-pager | grep -E 'NotifyTools|e2e-ega' | tail -5 | sed 's/^/    /'

log "== C: restart $ATK so qvm-start-daemon starts its GUI daemon with the feature"
qvm-shutdown --wait --timeout 120 "$ATK"
qvm-start "$ATK" || exit 1
sleep 8
log "GUI daemon command lines:"
pgrep -af '^/usr/bin/qubes-guid ' | sed 's/^/    /'
log "shim loaded by the restarted agent in $ATK?"
qvm-run -p -u root "$ATK" 'p=$(pgrep -o -x qrexec-agent); echo agent_pid=$p; tr "\0" "\n" < /proc/$p/environ | grep LD_PRELOAD; grep -c ega-hang /proc/$p/maps; journalctl -b -u qubes-qrexec-agent --no-pager | grep -c "cannot be preloaded"'

log "== D: control run, no flag file: copy in $ATK, then a new window in $VIC"
qvm-run -q "$ATK" 'xfce4-terminal --title=egaatk -x sleep 900' &
ATKWIN=$(wait_win "$ATK" egaatk 90 | awk '{print $1}')
log "$ATK window: $ATKWIN"
if [ -z "$ATKWIN" ] || [ "$ATKWIN" = TIMEOUT ]; then
    list_win "$ATK"
    exit 1
fi
show_locks
press_copy "$ATKWIN" control
for i in 1 2 3; do sleep 0.5; show_locks; done
log "clipboard files after the control copy:"
ls -la --time-style=full-iso /run/qubes/qubes-clipboard.bin* 2>&1 | sed 's/^/    /'
cat /run/qubes/qubes-clipboard.bin.metadata 2>/dev/null | tr '\n' ' ' | sed 's/^/    /'; echo
show_guid "$ATK"
log "start a window in $VIC (control)"
T0=$(date +%s.%N)
qvm-run -q "$VIC" 'xfce4-terminal --title=egavic1 -x sleep 900' &
R=$(wait_win "$VIC" egavic1 60)
log "$VIC window egavic1: $R (seconds after qvm-run: $(elapsed "$T0"))"

log "== E: hang run: $ATK withholds the reply of the clipboard call"
qvm-run -p -u root "$ATK" 'systemd-run --on-active=2 /usr/bin/touch /run/ega-hang >/dev/null 2>&1 && echo flag_timer_set'
sleep 5
( for i in $(seq 1 25); do grep -E ":$LOCKINO " /proc/locks | sed "s/^/    [$(ts)] /"; sleep 0.2; done ) > "$W/locks-hang.txt" &
SAMPLER=$!
press_copy "$ATKWIN" hang
wait "$SAMPLER"
log "lock samples every 0.2 s during the 5 s after the key press:"
sort -u -k3 "$W/locks-hang.txt" | head -10
show_locks
show_guid "$ATK"
log "start a window in $VIC while the flag is set"
T1=$(date +%s.%N)
qvm-run -q "$VIC" 'xfce4-terminal --title=egavic2 -x sleep 900' &
R=$(wait_win "$VIC" egavic2 25)
log "$VIC window egavic2 within 25 s: $R"
log "$VIC windows now:"
list_win "$VIC"
show_guid "$VIC"
VP=$(guid_pid "$VIC")
log "kernel stack of $VIC guid:"
head -6 "/proc/$VP/stack" 2>/dev/null | sed 's/^/    /'
show_locks
log "release: remove the flag in $ATK"
T2=$(date +%s.%N)
qvm-run -p -u root "$ATK" 'ls -la --time-style=full-iso /run/ega-hang; rm -f /run/ega-hang; echo flag_removed'
R=$(wait_win "$VIC" egavic2 30)
log "$VIC window egavic2 after release: $R (seconds after release: $(elapsed "$T2"); after qvm-run: $(elapsed "$T1"))"
show_locks
show_guid "$ATK"
show_guid "$VIC"
log "qrexec agent journal in $ATK:"
qvm-run -p -u root "$ATK" 'journalctl -u qubes-qrexec-agent --since "-3min" --no-pager | grep -v VMRootShell | tail -12' | sed 's/^/    /'
log "guid logs:"
tail -5 "/var/log/qubes/guid.$ATK.log" 2>/dev/null | sed 's/^/    atk: /'
tail -5 "/var/log/qubes/guid.$VIC.log" 2>/dev/null | sed 's/^/    vic: /'
log "== done"
