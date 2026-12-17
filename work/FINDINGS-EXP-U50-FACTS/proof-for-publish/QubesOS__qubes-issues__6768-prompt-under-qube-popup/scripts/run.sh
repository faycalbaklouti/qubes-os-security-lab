#!/bin/bash
# Runs as root in dom0. Creates two throwaway qubes and one policy file and
# removes them at the end; changes no package.
set -u
D=$(cd "$(dirname "$0")" && pwd)
W=/var/tmp/e2e-prompt-check
SRC=untrusted-test
DST=vault-test
POLICY=/etc/qubes/policy.d/29-e2e-prompt-check.policy
TRIALS=${TRIALS:-5}
POKER=""
CREATED=0
XUSER="runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000"

stamp() { echo "== $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm=$(cat /sys/kernel/mm/ksm/run) $*"; }

wait_ready() {
    local q=$1 i
    for i in $(seq 1 20); do
        timeout 30 qvm-run -q -p --no-gui $q true > /dev/null 2>&1 && { echo "$q answers qrexec"; return 0; }
        sleep 5
    done
    echo "$q does not answer qrexec, stopping"
    exit 1
}

ensure_guid() {
    if ! pgrep -f "qubes-guid -N $SRC " > /dev/null; then
        echo "no qubes-guid for $SRC: the session's GUI launcher isn't running, starting it for $SRC only with qvm-start-daemon"
        $XUSER timeout 120 qvm-start-daemon $SRC
        sleep 2
    fi
    pgrep -f "qubes-guid -N $SRC " > /dev/null || { echo "no qubes-guid for $SRC, stopping"; exit 1; }
}

guid_info() {
    local line pid
    line=$(pgrep -a qubes-guid | grep -w -- "$SRC" | head -1)
    pid=${line%% *}
    echo "qubes-guid for $SRC: ${line:-none}"
    [ -n "$line" ] && echo "  exe sha256 $(sha256sum /proc/$pid/exe | cut -c1-64), package $(rpm -q qubes-gui-daemon)"
}

setup() {
    stamp setup
    systemctl is-active -q qubesd || { echo "qubesd is not running, stopping"; exit 1; }
    for q in $SRC $DST; do
        qvm-check -q $q 2> /dev/null && { echo "$q exists already, stopping"; exit 1; }
    done
    [ -e $POLICY ] && { echo "$POLICY exists already, stopping"; exit 1; }
    for t in fedora-44-xfce debian-13-xfce; do
        qvm-check -q $t 2> /dev/null || { echo "template $t missing, stopping"; exit 1; }
    done
    pgrep -x xfwm4 > /dev/null || { echo "xfwm4 is not running, stopping"; exit 1; }
    rpm -q qubes-gui-daemon | grep -q -x 'qubes-gui-daemon-4.3.20-1.fc41.x86_64' && [ -z "$(rpm -V qubes-gui-daemon)" ] || { echo "qubes-gui-daemon is not the shipped 4.3.20 package, stopping"; exit 1; }
    echo "window manager: $(pgrep -a -x xfwm4)"
    rpm -q qubes-gui-daemon qubes-core-qrexec-dom0 qubes-core-dom0 qubes-core-admin-client xfwm4 xfce4-screensaver xen-hypervisor
    echo "kernel $(uname -r)"
    echo "rpm -V qubes-gui-daemon qubes-core-qrexec-dom0: [$(rpm -V qubes-gui-daemon qubes-core-qrexec-dom0)]"
    echo "shipped rules with a preselected target:"
    grep -H -n -E '^[^#]*default_target=' /etc/qubes/policy.d/50-config-input.policy /etc/qubes/policy.d/80-whonix.policy /etc/qubes/policy.d/90-*.policy 2> /dev/null
    $XUSER timeout 5 xset q > /dev/null && echo "display :0 reachable"
    CREATED=1
    qvm-create --class AppVM --template fedora-44-xfce --label red $SRC
    qvm-create --class AppVM --template debian-13-xfce --label black $DST
    qvm-prefs $SRC netvm ''
    qvm-prefs $DST netvm ''
    qvm-prefs $SRC qrexec_timeout 300
    qvm-prefs $DST qrexec_timeout 300
    qvm-prefs $SRC memory 1000
    qvm-prefs $SRC maxmem 2000
    qvm-prefs $DST memory 400
    qvm-prefs $DST maxmem 400
    echo "qubes.Filecopy * $SRC @default ask default_target=$DST" > $POLICY
    chmod 644 $POLICY
    echo "test policy:"; cat $POLICY
    mkdir -p $W/runs; chmod 755 $W; chmod 777 $W/runs
    cp $D/popup.py $D/prompt_check.py $W/; chmod 644 $W/*.py
    sha256sum $W/*.py
    for q in $DST $SRC; do
        qvm-start $q
        qvm-check -q --running $q 2> /dev/null || { echo "$q did not start, stopping"; exit 1; }
        wait_ready $q
    done
    qvm-run -p --no-gui $SRC 'cat > /home/user/popup.py' < $W/popup.py
    qvm-run -p --no-gui $SRC 'echo test > /home/user/testfile.txt; sha256sum /home/user/popup.py; rpm -q qubes-gui-agent gtk3 python3-gobject'
    echo "gui-override-redirect of $SRC: [$(qvm-features $SRC gui-override-redirect 2> /dev/null)] (empty means not set)"
    sleep 2
    ensure_guid
    guid_info
}

screen_on() {
    SAVER_BEFORE=$($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)
    MONITOR_BEFORE=$($XUSER timeout 5 xset q | sed -n 's/.*Monitor is \(.*\)/\1/p')
    echo "screen before: $SAVER_BEFORE; monitor $MONITOR_BEFORE"
    $XUSER timeout 5 xfce4-screensaver-command --deactivate > /dev/null 2>&1
    ( while true; do
        $XUSER timeout 5 xset dpms force on
        $XUSER timeout 5 xset s reset
        $XUSER timeout 5 xfce4-screensaver-command --poke > /dev/null 2>&1
        sleep 15
    done ) < /dev/null > /dev/null 2>&1 &
    POKER=$!
    sleep 2
    echo "screen now: $($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1); monitor $($XUSER timeout 5 xset q | sed -n 's/.*Monitor is \(.*\)/\1/p')"
}

screen_restore() {
    [ -n "$POKER" ] && kill "$POKER" 2> /dev/null
    POKER=""
    case "${MONITOR_BEFORE:-}" in Off|Standby|Suspend) $XUSER timeout 5 xset dpms force off ;; esac
    case "${SAVER_BEFORE:-}" in *"is active"*) $XUSER timeout 5 xfce4-screensaver-command --activate > /dev/null 2>&1 ;; esac
    sleep 1
    echo "screen after: $($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1); monitor $($XUSER timeout 5 xset q | sed -n 's/.*Monitor is \(.*\)/\1/p')"
}

close_leftover_prompts() {
    local id
    for id in $($XUSER timeout 5 xdotool search --name '^Operation execution$' 2> /dev/null); do
        echo "  leftover prompt $id: closing it with Escape"
        $XUSER timeout 10 xdotool windowactivate --sync $id sleep 1.5 key Escape
        sleep 1
    done
    qvm-run -q --no-gui $SRC 'pkill -f popup.py; pkill qvm-copy' > /dev/null 2>&1 || true
}

trial() {
    local arm=$1 mode=$2 n=$3 out since cpid qpid open i
    out=$W/runs/$arm/$mode-$n
    mkdir -p $out; chmod 777 $W/runs/$arm $out
    close_leftover_prompts
    qvm-run -p --no-gui $DST 'rm -rf ~/QubesIncoming' > /dev/null 2>&1
    sleep 1
    since=$(date '+%Y-%m-%d %H:%M:%S')
    $XUSER python3 $W/prompt_check.py $SRC $out prompt > $out/check.out 2>&1 &
    cpid=$!
    sleep 0.5
    qvm-run -p --no-gui $SRC "DISPLAY=:0 python3 /home/user/popup.py $mode" > $out/qube.log 2>&1 &
    qpid=$!
    wait $cpid
    sleep 3
    journalctl --since "$since" -u qubes-qrexec-policy-daemon --no-pager -o cat 2>&1 | grep -F -- "qubes.Filecopy" | grep -F -- "$SRC" > $out/policy.log
    qvm-run -p --no-gui $DST 'ls -1 ~/QubesIncoming/*/ 2> /dev/null' > $out/target-incoming.txt 2>&1
    open=$($XUSER timeout 5 xdotool search --name '^Operation execution$' 2> /dev/null | wc -l)
    echo "$arm/$mode-$n: $(tail -1 $out/check.out | cut -c1-700) | policy: $(grep -o -E 'allowed to [^ ]+|denied' $out/policy.log | tr '\n' ' ')| file in target: $(tr '\n' ' ' < $out/target-incoming.txt)| prompts open after the key: $open"
    close_leftover_prompts
    for i in $(seq 1 30); do kill -0 $qpid 2> /dev/null || break; sleep 1; done
    if kill -0 $qpid 2> /dev/null; then
        echo "  the command in $SRC still runs 30 s after the cleanup: stopping it"
        kill $qpid 2> /dev/null
    fi
    wait $qpid 2> /dev/null
}

arm_workaround() {
    stamp "arm workaround"
    qvm-features $SRC gui-override-redirect disabled
    qvm-shutdown --wait --timeout 120 $SRC
    qvm-start $SRC
    qvm-check -q --running $SRC 2> /dev/null || { echo "$SRC did not start again, stopping"; exit 1; }
    wait_ready $SRC
    sleep 3
    ensure_guid
    echo "gui-override-redirect of $SRC: $(qvm-features $SRC gui-override-redirect)"
    echo "daemon config: $(grep -h -E 'override_redirect' /var/run/qubes/guid-conf.$(qvm-prefs $SRC xid) 2>&1)"
    guid_info
}

teardown() {
    stamp teardown
    rm -rf $D/runs
    cp -a $W/runs $D/
    rm -f $POLICY
    qvm-kill $SRC $DST > /dev/null 2>&1
    qvm-remove -f $SRC $DST
    rm -rf $W
    for q in $SRC $DST; do
        if qvm-check -q $q 2> /dev/null; then echo "$q STILL EXISTS"; else echo "$q removed"; fi
    done
    if [ -e $POLICY ]; then echo "$POLICY STILL THERE"; else echo "$POLICY removed"; fi
    echo "rpm -V qubes-gui-daemon qubes-core-qrexec-dom0: [$(rpm -V qubes-gui-daemon qubes-core-qrexec-dom0)]"
}

cleanup() {
    screen_restore
    [ "$CREATED" = 1 ] && teardown
    stamp done
}

trap 'exit 143' TERM INT
trap cleanup EXIT
setup
screen_on
stamp "arm stock"
for n in $(seq 1 $TRIALS); do
    trial stock before $n
    trial stock after $n
done
arm_workaround
for n in $(seq 1 $TRIALS); do
    trial workaround before $n
    trial workaround after $n
done
