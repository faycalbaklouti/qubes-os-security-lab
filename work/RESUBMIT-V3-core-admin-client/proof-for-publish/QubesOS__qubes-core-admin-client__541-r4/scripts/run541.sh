#!/bin/bash
# Live run for QubesOS/qubes-core-admin-client#541 in this dom0, as root.
# qubes-core-dom0 from qubes-core-admin main d6f47cb4, then the client in
# three arms: main 5045a7b, the branch 6ae22af, main again. In each arm the domains
# widget and qvm-start-daemon --all --watch run on that library while
# qubesd logs every dom0 call (QUBES_LOG_DOM0_CALL=1). Holds /root/e2e/LOCK
# and /root/e2e/LOCK.display and puts the signed stock packages back.
set -u
LANE=qubes-core-admin-client-test
D=/root/e2e/T541
LOG=$D/run.log
Q=test-qube
DROPIN=/run/systemd/system/qubesd.service.d/t541.conf
UENV="XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
XENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
BUSY='(^|/)qvm-(create|clone|remove|start|shutdown|kill|backup|backup-restore|prefs|features|tags|volume|device|pool|template)( |$)'
exec >>"$LOG" 2>&1
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
swaplog() { echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
user_systemctl() { sudo -u user env $UENV systemctl --user "$@"; }
guid_of() { pgrep -f "qubes-guid .*-N $1( |$)" | head -1; }

wait_quiet() {
    for _ in $(seq 900); do
        if ! qvm-ls --raw-data --fields STATE | grep -q Transient && ! pgrep -f "$BUSY" >/dev/null; then
            return 0
        fi
        sleep 2
    done
    log "host not quiet for 30 min: $(pgrep -a -f "$BUSY" | head -3 | tr '\n' ';')"
    [ "$1" = strict ] && exit 1
    return 0
}

stop_daemon() {
    pkill -u user -f 'qvm-start-daemon --all --watch'
    for _ in $(seq 20); do pgrep -u user -f 'qvm-start-daemon --all --watch' >/dev/null || return 0; sleep 0.5; done
}

start_daemon() {
    sudo -u user env $UENV setsid qvm-start-daemon --all --watch </dev/null >"$D/start-daemon-$1.log" 2>&1 8>&- 9>&- &
}

# The journal's wall-clock timestamps on this host are out of order (other
# runs move the dom0 clock), so --since/--until misses entries; a cursor
# follows the journal's own order.
journal_cursor() {
    journalctl -u qubesd -n 1 --show-cursor -o cat | sed -n 's/^-- cursor: //p'
}

count_calls() {
    local f="$D/calls-$1-$2.txt"
    journalctl -u qubesd --after-cursor "$3" -o cat > "$f"
    log "[$1] $2 window, the $4 s after the qubesd journal cursor taken at its start: dom0 Admin API calls logged by qubesd:"
    grep -o "received call b'[^']*'" "$f" | sort | uniq -c | sort -rn
    log "[$1] $2 window: admin.vm.CurrentState calls: $(grep -c "received call b'admin.vm.CurrentState'" "$f"); all calls: $(grep -c 'received call' "$f"); admin.vm.Create.* and admin.vm.Start calls (other activity): $(grep -c "received call b'admin.vm.Create\|received call b'admin.vm.Start'" "$f")"
}

wait_guid() {
    for _ in $(seq 40); do [ -n "$(guid_of "$Q")" ] && return 0; sleep 0.5; done
    return 1
}

widget_shot() {
    local w geo
    for w in $(env $XENV timeout 10 xdotool search --classname qui-domains); do
        env $XENV timeout 10 xprop -id "$w" _XEMBED_INFO | grep -q '=' || continue
        geo=$(env $XENV timeout 10 xdotool getwindowgeometry --shell "$w")
        local X Y WIDTH HEIGHT
        eval "$(echo "$geo" | grep -E '^(X|Y|WIDTH|HEIGHT)=')"
        env $XENV timeout 10 xdotool mousemove --sync $((X + WIDTH / 2)) $((Y + HEIGHT / 2)) click 1
        sleep 3
        env $XENV timeout 30 python3 "$D/shot.py" "$D/shots/$1.png"
        env $XENV timeout 10 xdotool key Escape
        env $XENV timeout 10 xdotool mousemove 512 700
        log "widget menu captured as shots/$1.png (tray icon window $w at $X,$Y)"
        return 0
    done
    log "widget tray icon not found, no capture for $1"
}

exec 9>/root/e2e/LOCK
log "waiting for /root/e2e/LOCK"
flock -w 14400 9 || { log "lock not obtained within 4 h"; exit 1; }
exec 8>/root/e2e/LOCK.display
flock -w 3600 8 || { log "display lock not obtained within 1 h"; exit 1; }
log "=== qubes-core-admin-client#541 live run; lock and display lock held by pid $$"
log "host: $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); $(cat /etc/qubes-release); kernel $(uname -r); xen $(xl info xen_version)"
log "KSM in dom0: run=$(cat /sys/kernel/mm/ksm/run)"
log "qubes: $(qvm-ls --raw-list | wc -l) in total, $(qvm-ls --raw-data --fields STATE | grep -c Running) running"
rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client qubes-desktop-linux-manager | tr '\n' ' '; echo
for f in "$D"/stock/*.rpm; do rpm -K "$f"; done
for f in "$D"/rpms/*/SOURCE_COMMIT; do echo "$f: $(cat "$f")"; done
log "rpm -V before:"; rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client; echo "rpm -V exit $?"
PRE_QD=$(user_systemctl is-active qubes-widget@qui-domains)
PRE_SD=$(pgrep -u user -f 'qvm-start-daemon --all --watch' | wc -l)
log "before: qubes-widget@qui-domains is $PRE_QD; qvm-start-daemon --all --watch processes: $PRE_SD"
[ "$PRE_QD" = active ] && [ "$PRE_SD" -gt 0 ] || { log "the session tools don't run here; stopping before any change"; exit 1; }
mkdir -p "$D/shots"
swaplog "SWAP START qubes-core-dom0-4.4.1 (core-admin main d6f47cb4) and client RPMs main 5045a7b / branch 6ae22af / main (python3-qubesadmin, qubes-core-admin-client 4.4.3); qubesd drop-in QUBES_LOG_DOM0_CALL=1; throwaway qube $Q; stock restored at the end (boot_id $(cat /proc/sys/kernel/random/boot_id))"

restore() {
    log "##### restore"
    qvm-kill "$Q" >/dev/null 2>&1; qvm-remove -f "$Q" >/dev/null 2>&1 && log "$Q removed"
    stop_daemon
    wait_quiet loose
    rpm -Uvh --oldpackage --replacepkgs "$D"/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm \
        "$D"/stock/python3-qubesadmin-4.3.36-1.fc41.noarch.rpm "$D"/stock/qubes-core-admin-client-4.3.36-1.fc41.noarch.rpm
    rm -f "$DROPIN"; systemctl daemon-reload
    wait_quiet loose
    systemctl restart qubesd
    log "now: $(rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client | tr '\n' ' '); qubesd $(systemctl is-active qubesd)"
    user_systemctl restart qubes-widget@qui-domains
    start_daemon restored
    sleep 5
    log "rpm -V after:"; rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client; echo "rpm -V exit $?"
    log "qui-domains $(user_systemctl is-active qubes-widget@qui-domains); qvm-start-daemon processes $(pgrep -u user -f 'qvm-start-daemon --all --watch' | wc -l); drop-in present: $(test -e "$DROPIN" && echo yes || echo no); $Q present: $(qvm-check -q "$Q" 2>/dev/null && echo yes || echo no)"
    swaplog "SWAP END stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin and qubes-core-admin-client 4.3.36-1.fc41 restored; drop-in removed; $Q removed; widget and qvm-start-daemon restarted"
    log "=== done"
}
trap restore EXIT

qvm-create -t fedora-44-xfce -l red --property netvm= --property memory=800 --property maxmem=800 --property vcpus=1 "$Q" || exit 1
log "throwaway qube $Q created"
mkdir -p "$(dirname "$DROPIN")"
printf '[Service]\nEnvironment=QUBES_LOG_DOM0_CALL=1\nExecStart=\nExecStart=/usr/bin/qubesd --verbose\n' > "$DROPIN"
systemctl daemon-reload
wait_quiet strict
rpm -Uvh --oldpackage --replacepkgs "$D"/rpms/core/qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
rpm -q qubes-core-dom0 | grep -qx 'qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch' || { log "core-dom0 main not installed"; exit 1; }
wait_quiet strict
systemctl restart qubesd
log "dom0 now: $(rpm -q qubes-core-dom0); qubesd $(systemctl is-active qubesd)"

arm() {
    local name=$1 dir=$2 t g
    log "##### ARM $name: $dir"
    rpm -Uvh --oldpackage --replacepkgs --nodeps "$D"/rpms/"$dir"/python3-qubesadmin-*.rpm "$D"/rpms/"$dir"/qubes-core-admin-client-*.rpm
    rpm -q python3-qubesadmin | grep -q "\.$dir\." || { log "the $dir client is not installed"; exit 1; }
    log "client now: $(rpm -q python3-qubesadmin qubes-core-admin-client | tr '\n' ' ')"
    sha256sum /usr/lib/python3.13/site-packages/qubesadmin/app.py

    log "[$name] start: $Q runs before qvm-start-daemon connects"
    stop_daemon
    wait_quiet strict
    qvm-start "$Q"
    log "[$name] $Q: $(qvm-ls --raw-data --fields STATE "$Q"); its qubes-guid before the daemon starts: $(guid_of "$Q" || true)"
    c=$(journal_cursor)
    user_systemctl restart qubes-widget@qui-domains
    start_daemon "$name"
    sleep 15
    count_calls "$name" start "$c" 15
    sleep 2
    wait_guid && g=yes || g=no
    log "[$name] qvm-start-daemon started qubes-guid for the running $Q when it connected: $g ($(pgrep -a -f "qubes-guid .*-N $Q( |$)" | head -1 | cut -c1-60))"

    log "[$name] reconnect: $Q's qubes-guid stopped, then qubesd restarted"
    pkill -f "qubes-guid .*-N $Q( |$)"
    for _ in $(seq 20); do [ -z "$(guid_of "$Q")" ] && break; sleep 0.5; done
    rm -f "/var/run/qubes/guid-running.$(qvm-prefs "$Q" xid)"
    log "[$name] $Q's qubes-guid now: $(guid_of "$Q" || true)"
    wait_quiet strict
    c=$(journal_cursor)
    uc=$(journalctl _UID=1000 -n 1 --show-cursor -o cat | sed -n 's/^-- cursor: //p')
    systemctl restart qubesd
    sleep 30
    count_calls "$name" restart "$c" 30
    sleep 2
    wait_guid && g=yes || g=no
    log "[$name] after the reconnect qvm-start-daemon started qubes-guid for $Q again: $g"
    widget_shot "$name-1-after-reconnect-$Q-running"

    log "[$name] events: shutdown, start, shutdown"
    qvm-shutdown --wait "$Q"
    sleep 2
    log "[$name] $Q: $(qvm-ls --raw-data --fields STATE "$Q"); its qubes-guid: $(guid_of "$Q" || echo none)"
    widget_shot "$name-2-after-shutdown-$Q-halted"
    qvm-start "$Q"
    wait_guid && g=yes || g=no
    log "[$name] $Q: $(qvm-ls --raw-data --fields STATE "$Q"); qubes-guid started on domain-start: $g"
    qvm-shutdown --wait "$Q"
    log "[$name] $Q: $(qvm-ls --raw-data --fields STATE "$Q")"
    log "[$name] qvm-ls: $(qvm-ls --raw-data --fields NAME,STATE dom0 "$Q" | tr '\n' ' ')"
    log "[$name] still running: qui-domains $(pgrep -u user -f /usr/bin/qui-domains >/dev/null && echo yes || echo no), qvm-start-daemon $(pgrep -u user -f 'qvm-start-daemon --all --watch' >/dev/null && echo yes || echo no)"
    journalctl _UID=1000 --after-cursor "$uc" -o cat | grep -E 'Traceback|Error|error' | sort | uniq -c | head -15 | sed 's/^/      user journal: /'
    log "##### ARM $name done"
}

arm main-before main
arm branch t541
arm main-after main
