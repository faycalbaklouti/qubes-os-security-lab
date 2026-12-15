#!/bin/bash
# Live check of QubesOS/qubes-core-admin-client#541 (revision c401443b, tree 43b50ff4) in this dom0, run as root.
# Whole main stack: qubes-core-dom0 main d6f47cb4, then the client as three arms: main e0746d6, the revision,
# main again. Holds /root/e2e/LOCK for the whole run and puts the signed stock packages back at the end.
set -u
LANE=RESUBMIT-CODE-core-admin-client-w2a
D=/root/e2e/$LANE
LOG=$D/run-541.log
Q=e2e-cacw2a-a
DROPIN=/run/systemd/system/qubesd.service.d/e2e-cacw2a-541.conf
UENV="XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
SITE=/usr/lib/python3.13/site-packages/qubesadmin
CORE_MAIN=$D/rpms/l1d6f47cb4/qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch.rpm
# qvm-* commands of other lanes that talk to qubesd; qubesd is never restarted while one of them runs
BUSY='(^|/)qvm-(create|clone|remove|start|shutdown|kill|backup|backup-restore|prefs|features|tags|volume|device|pool|template)( |$)'
exec >>"$LOG" 2>&1
log() { echo "[$(date -u +%H:%M:%S)] $*"; }
swaplog() { echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
user_systemctl() { sudo -u user env $UENV systemctl --user "$@"; }
# wait until no qube is Transient and no BUSY command runs; strict: stop the run after 30 min, loose: go on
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
stop_daemon() { pkill -u user -f "qvm-start-daemon --all --watch"; sleep 2; }
# count_calls <arm> <window> <start epoch> <seconds>: dom0 Admin API calls that qubesd logged in the window
count_calls() {
    f="$D/calls-$1-$2.txt"
    journalctl -u qubesd --since "@$3" --until "@$(($3 + $4))" -o cat > "$f"
    log "[$1] $2 window: dom0 Admin API calls in the $4 s from $(date -u -d "@$3" +%H:%M:%S) (qubesd QUBES_LOG_DOM0_CALL=1):"
    grep -o "received call b'[^']*'" "$f" | sort | uniq -c | sort -rn
    log "[$1] $2 window: admin.vm.CurrentState calls: $(grep -c "received call b'admin.vm.CurrentState'" "$f"); all calls: $(grep -c 'received call' "$f"); admin.vm.Create.* and admin.vm.Start calls (other activity on the host): $(grep -c "received call b'admin.vm.Create\|received call b'admin.vm.Start'" "$f")"
}

exec 9>/root/e2e/LOCK
log "waiting for /root/e2e/LOCK"
flock -w 14400 9 || { log "lock not obtained within 4 h"; exit 1; }
exec 8>/root/e2e/LOCK.display
flock -w 3600 8 || { log "display lock not obtained within 1 h"; exit 1; }
log "=== core-admin-client#541 revision c401443b run; lock and display lock held by pid $$"
log "host: $(hostname) (uname -n $(uname -n)) boot_id $(cat /proc/sys/kernel/random/boot_id); $(cat /etc/qubes-release); kernel $(uname -r); xen $(xl info xen_version)"
log "KSM in dom0: run=$(cat /sys/kernel/mm/ksm/run)"
log "enabled dom0 repositories: $(awk '/^\[/{s=$0} /^enabled *= *1/{print s}' /etc/yum.repos.d/qubes-dom0.repo | tr '\n' ' ')"
rpm -q qubes-core-dom0 qubes-core-dom0-linux qubes-core-qrexec-dom0 python3-qubesadmin qubes-core-admin-client qubes-desktop-linux-manager xen | tr '\n' ' '; echo
for f in $D/stock/*.rpm; do rpm -K "$f"; done
for f in $D/rpms/*/SOURCE_COMMIT; do echo "$f: $(cat "$f")"; done
log "rpm -V before the swap:"; rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client; echo "rpm -V exit $?"
PRE_QD=$(user_systemctl is-active qubes-widget@qui-domains)
PRE_SD=$(pgrep -u user -f "qvm-start-daemon --all --watch" | wc -l)
log "before: qubes-widget@qui-domains is $PRE_QD; qvm-start-daemon --all --watch processes: $PRE_SD"
[ "$PRE_QD" = active ] && [ "$PRE_SD" -gt 0 ] || { log "the session tools don't run on this host; nothing to measure, stopping before any change"; exit 1; }
swaplog "SWAP START qubes-core-dom0-4.4.1 (main d6f47cb4) and the client from main e0746d6, revision c401443b, main again (python3-qubesadmin, qubes-core-admin-client 4.4.3); qubesd drop-in QUBES_LOG_DOM0_CALL=1; throwaway qube $Q; stock restored at the end (boot_id $(cat /proc/sys/kernel/random/boot_id))"

restore() {
    log "##### restore"
    qvm-kill "$Q" 2>/dev/null; qvm-remove -f "$Q" && log "$Q removed"
    stop_daemon
    [ "$PRE_QD" = active ] || user_systemctl stop qubes-widget@qui-domains
    wait_quiet loose
    rpm -Uvh --oldpackage --replacepkgs $D/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm \
        $D/stock/python3-qubesadmin-4.3.36-1.fc41.noarch.rpm $D/stock/qubes-core-admin-client-4.3.36-1.fc41.noarch.rpm
    rm -f "$DROPIN"; systemctl daemon-reload
    wait_quiet loose
    systemctl restart qubesd
    log "now: $(rpm -q qubes-core-dom0 python3-qubesadmin qubes-core-admin-client | tr '\n' ' '); qubesd $(systemctl is-active qubesd)"
    [ "$PRE_QD" = active ] && user_systemctl restart qubes-widget@qui-domains
    [ "$PRE_SD" -gt 0 ] && sudo -u user env $UENV setsid qvm-start-daemon --all --watch </dev/null >/dev/null 2>&1 &
    log "rpm -V after the restore:"; rpm -V qubes-core-dom0 python3-qubesadmin qubes-core-admin-client; echo "rpm -V exit $?"
    log "qui-domains is $(user_systemctl is-active qubes-widget@qui-domains); qvm-start-daemon processes $(pgrep -u user -f 'qvm-start-daemon --all --watch' | wc -l); drop-in present: $(test -e "$DROPIN" && echo yes || echo no)"
    swaplog "SWAP END restored stock qubes-core-dom0-4.3.53-1.fc41, python3-qubesadmin and qubes-core-admin-client 4.3.36-1.fc41; drop-in removed; $Q removed"
    log "=== done"
}
trap restore EXIT

qvm-create -t fedora-44-xfce -l red --property netvm= --property memory=800 --property maxmem=800 --property vcpus=1 "$Q" || exit 1
log "throwaway qube $Q created"
mkdir -p "$(dirname "$DROPIN")"
printf '[Service]\nEnvironment=QUBES_LOG_DOM0_CALL=1\nExecStart=\nExecStart=/usr/bin/qubesd --verbose\n' > "$DROPIN"
systemctl daemon-reload
wait_quiet strict
rpm -Uvh --oldpackage --replacepkgs "$CORE_MAIN"
rpm -q qubes-core-dom0 | grep -qx 'qubes-core-dom0-4.4.1-1.l1d6f47cb4.fc41.noarch' || { log "qubes-core-dom0 main not installed: $(rpm -q qubes-core-dom0)"; exit 1; }
wait_quiet strict
systemctl restart qubesd
log "dom0 now: $(rpm -q qubes-core-dom0); qubesd $(systemctl is-active qubesd)"

arm() {
    name=$1; dir=$2
    log "##### ARM $name: $dir"
    rpm -Uvh --oldpackage --replacepkgs --nodeps $D/rpms/$dir/python3-qubesadmin-*.rpm $D/rpms/$dir/qubes-core-admin-client-*.rpm
    log "client now: $(rpm -q python3-qubesadmin qubes-core-admin-client | tr '\n' ' ')"
    rpm -q python3-qubesadmin | grep -q "\.$dir\." || { log "the $dir client is not installed"; exit 1; }
    sha256sum $SITE/app.py
    ARMT=$(date +%s)
    user_systemctl restart qubes-widget@qui-domains
    stop_daemon
    sudo -u user env $UENV setsid qvm-start-daemon --all --watch </dev/null >"$D/start-daemon-$name.log" 2>&1 &
    sleep 17
    count_calls "$name" start "$ARMT" 15
    log "session tools: $(pgrep -a -u user -f '/usr/bin/qui-domains|qvm-start-daemon --all --watch' | tr '\n' ';')"
    pgrep -u user -f /usr/bin/qui-domains >/dev/null && pgrep -u user -f 'qvm-start-daemon --all --watch' >/dev/null || { log "[$name] a session tool is not running: $(tail -3 "$D/start-daemon-$name.log" | tr '\n' ' '); stopping"; exit 1; }
    wait_quiet strict
    T=$(date +%s)
    systemctl restart qubesd
    sleep 32
    count_calls "$name" restart "$T" 30
    log "[$name] regression: qvm-ls states, then start and stop $Q while both tools run"
    qvm-ls --raw-data --fields NAME,STATE dom0 "$Q"
    qvm-start "$Q"
    sleep 8
    log "[$name] $Q: $(qvm-ls --raw-data --fields STATE "$Q"); its qubes-guid: $(pgrep -a -f "qubes-guid .*-N $Q( |$)" | head -1)"
    qvm-shutdown --wait --timeout 120 "$Q"
    log "[$name] $Q: $(qvm-ls --raw-data --fields STATE "$Q")"
    log "[$name] still running: qui-domains $(pgrep -u user -f /usr/bin/qui-domains >/dev/null && echo yes || echo no), qvm-start-daemon $(pgrep -u user -f 'qvm-start-daemon --all --watch' >/dev/null && echo yes || echo no)"
    journalctl _UID=1000 --since "@$ARMT" -o cat | grep -E "Traceback|Error|error" | sort | uniq -c | head -15 | sed 's/^/      user journal: /'
    log "##### ARM $name done"
}

arm main-before cac541main
arm revision cac541rev
arm main-after cac541main
