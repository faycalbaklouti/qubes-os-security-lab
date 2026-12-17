#!/bin/bash
# Runs as root in dom0. Creates two throwaway qubes and one policy file, runs
# the prompt trials with the official qubes-core-qrexec package and with the
# patched build, then puts the official package back and removes the qubes.
set -u
D=$(cd "$(dirname "$0")" && pwd)
W=/var/tmp/e2e-prompt-check
SRC=untrusted-test
DST=vault-test
POLICY=/etc/qubes/policy.d/29-e2e-prompt-check.policy
STOCK_RPM=$D/rpms/qubes-core-qrexec-4.3.15-1.fc41.x86_64.rpm
FIX_RPM=$D/rpms/qubes-core-qrexec-4.3.15-1.fc41.fix.x86_64.rpm
AGENT=/usr/bin/qrexec-policy-agent
AGENT_PY=/usr/lib/python3.13/site-packages/qrexec/tools/qrexec_policy_agent.py
AGENT_SOCK=/var/run/qubes/policy-agent.sock
COVERED_TRIALS=${COVERED_TRIALS:-5}
PLAIN_TRIALS=${PLAIN_TRIALS:-3}
POKER=""
CREATED=0
SWAPPED=0
STARTED=0
SCREEN_CHANGED=0
DND_SET=0
AGENT_ENV=()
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
        echo "no qubes-guid for $SRC: starting it with qvm-start-daemon's launcher (the session's launcher skips qubes here, since this dom0's host name isn't dom0)"
        $XUSER timeout 120 python3 $W/start_gui.py $SRC 8>&- 9>&-
        sleep 3
    fi
    echo "qubes-guid for $SRC: $(pgrep -a -f "qubes-guid -N $SRC " | cut -d' ' -f2- | head -1)"
    pgrep -f "qubes-guid -N $SRC " > /dev/null || { echo "no qubes-guid for $SRC, stopping"; exit 1; }
}

agent_pid() { pgrep -u user -f "^/usr/bin/python3 $AGENT\$" | head -1; }

agent_info() {
    local pid
    pid=$(agent_pid)
    echo "policy agent: pid ${pid:-none}, $(rpm -q qubes-core-qrexec), module sha256 $(sha256sum $AGENT_PY | cut -c1-64), open fds ${pid:+$(ls /proc/$pid/fd | wc -l)}, of them on /root/e2e/LOCK*: ${pid:+$(ls -l /proc/$pid/fd | grep -c /root/e2e/LOCK)}"
}

restart_agent() {
    local old inode i
    old=$(agent_pid)
    if [ ${#AGENT_ENV[@]} = 0 ]; then
        [ -n "$old" ] || { echo "no policy agent running, stopping"; exit 1; }
        readarray -t AGENT_ENV < <(tr '\0' '\n' < /proc/$old/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|XDG_SESSION_ID|XDG_CURRENT_DESKTOP|XDG_DATA_DIRS|XDG_CONFIG_DIRS|HOME|USER|LOGNAME|PATH|LANG|SHELL)=')
    fi
    inode=$(stat -c %i $AGENT_SOCK 2> /dev/null)
    if [ -n "$old" ]; then
        kill $old
        for i in $(seq 1 50); do kill -0 $old 2> /dev/null || break; sleep 0.1; done
    fi
    runuser -u user -- env -i "${AGENT_ENV[@]}" setsid -f $AGENT >> $W/agent.log 2>&1 < /dev/null 8>&- 9>&-
    for i in $(seq 1 100); do
        [ -S $AGENT_SOCK ] && [ "$(stat -c %i $AGENT_SOCK)" != "$inode" ] && [ -n "$(agent_pid)" ] && break
        sleep 0.1
    done
    sleep 1
    echo "restarted the policy agent (was pid $old)"
    agent_info
}

install_pkg() {
    stamp "install $(basename $1)"
    rpm -Uvh --oldpackage --replacepkgs --noscripts --notriggers --nodeps "$1" 2>&1 | tail -1
    rpm -q qubes-core-qrexec
}

hide_other_windows() {
    local id vm desk n=0
    for id in $($XUSER timeout 5 xdotool search --onlyvisible --name '.' 2> /dev/null); do
        vm=$($XUSER timeout 5 xprop -id $id _QUBES_VMNAME 2> /dev/null | sed -n 's/.* = "\(.*\)"$/\1/p')
        case "$vm" in ""|$SRC|$DST) continue ;; esac
        desk=$($XUSER timeout 5 xdotool get_desktop_for_window $id 2> /dev/null) || continue
        [ "$desk" = 3 ] && continue
        echo "$id $desk $vm" >> $D/other-windows.txt
        $XUSER timeout 5 xdotool set_desktop_for_window $id 3
        n=$((n + 1))
    done
    [ $n -gt 0 ] && echo "  moved $n window(s) of other qubes to workspace 4 for the run"
    return 0
}

restore_other_windows() {
    local id desk vm n=0
    [ -f $D/other-windows.txt ] || return 0
    while read -r id desk vm; do
        $XUSER timeout 5 xdotool set_desktop_for_window $id $desk && n=$((n + 1))
    done < $D/other-windows.txt
    echo "moved $n window(s) of other qubes back to their workspace"
}

setup() {
    stamp setup
    systemctl is-active -q qubesd || { echo "qubesd is not running, stopping"; exit 1; }
    for q in $SRC $DST; do
        qvm-check -q $q 2> /dev/null && { echo "$q exists already, stopping"; exit 1; }
    done
    [ -e $POLICY ] && { echo "$POLICY exists already, stopping"; exit 1; }
    qvm-check -q fedora-44-xfce 2> /dev/null || { echo "template fedora-44-xfce missing, stopping"; exit 1; }
    pgrep -x xfwm4 > /dev/null || { echo "xfwm4 is not running, stopping"; exit 1; }
    [ "$(rpm -q qubes-core-qrexec)" = qubes-core-qrexec-4.3.15-1.fc41.x86_64 ] && [ -z "$(rpm -V qubes-core-qrexec)" ] || { echo "qubes-core-qrexec is not the shipped 4.3.15 package, stopping"; exit 1; }
    rpm -q qubes-core-qrexec qubes-core-qrexec-dom0 qubes-gui-daemon qubes-core-dom0 qubes-core-admin-client python3-xcffib xfwm4 xen-hypervisor
    echo "kernel $(uname -r)"
    echo "rpm -K of the two packages used:"
    rpm -K $STOCK_RPM $FIX_RPM
    sha256sum $STOCK_RPM $FIX_RPM
    echo "the patched package's requirements beyond the official one: $(comm -13 <(rpm -qp --requires $STOCK_RPM 2> /dev/null | sort) <(rpm -qp --requires $FIX_RPM 2> /dev/null | sort) | tr '\n' ' ')"
    echo "installed agent module sha256 $(sha256sum $AGENT_PY | cut -c1-64)"
    $XUSER timeout 5 xset q > /dev/null && echo "display :0 reachable"
    CREATED=1
    qvm-create --class AppVM --template fedora-44-xfce --label red $SRC
    qvm-create --class AppVM --template fedora-44-xfce --label black $DST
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
    cp $D/popup.py $D/prompt_check.py $D/start_gui.py $W/; chmod 644 $W/*.py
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
}

screen_on() {
    SAVER_BEFORE=$($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)
    MONITOR_BEFORE=$($XUSER timeout 5 xset q | sed -n 's/.*Monitor is \(.*\)/\1/p')
    echo "screen before: $SAVER_BEFORE; monitor $MONITOR_BEFORE"
    $XUSER timeout 5 xfconf-query -c xfce4-notifyd -p /do-not-disturb > /dev/null 2>&1 && { echo "do-not-disturb is set already, stopping"; exit 1; }
    $XUSER timeout 5 xfconf-query -c xfce4-notifyd -p /do-not-disturb -n -t bool -s true && DND_SET=1
    echo "notifications: do-not-disturb on for the run"
    $XUSER timeout 5 xfce4-screensaver-command --deactivate > /dev/null 2>&1
    ( while true; do
        $XUSER timeout 5 xset dpms force on
        $XUSER timeout 5 xset s reset
        $XUSER timeout 5 xfce4-screensaver-command --poke > /dev/null 2>&1
        sleep 15
    done ) < /dev/null > /dev/null 2>&1 8>&- 9>&- &
    POKER=$!
    SCREEN_CHANGED=1
    hide_other_windows
    sleep 12
    echo "screen now: $($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1); monitor $($XUSER timeout 5 xset q | sed -n 's/.*Monitor is \(.*\)/\1/p')"
}

screen_restore() {
    [ -n "$POKER" ] && kill "$POKER" 2> /dev/null
    POKER=""
    restore_other_windows
    [ "$DND_SET" = 1 ] && $XUSER timeout 5 xfconf-query -c xfce4-notifyd -p /do-not-disturb -r && DND_SET=0 && echo "notifications: do-not-disturb removed again"
    case "${MONITOR_BEFORE:-}" in Off|Standby|Suspend) $XUSER timeout 5 xset dpms force off ;; esac
    case "${SAVER_BEFORE:-}" in *"is active"*) $XUSER timeout 5 xfce4-screensaver-command --activate > /dev/null 2>&1 ;; esac
    sleep 1
    echo "screen after: $($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1); monitor $($XUSER timeout 5 xset q | sed -n 's/.*Monitor is \(.*\)/\1/p')"
}

close_leftover_prompts() {
    local id
    qvm-run -q --no-gui $SRC 'pkill -f popup.py; pkill qvm-copy' > /dev/null 2>&1 || true
    for id in $($XUSER timeout 5 xdotool search --name '^Operation execution$' 2> /dev/null); do
        echo "  leftover prompt $id: closing it with Escape"
        $XUSER timeout 10 xdotool windowactivate --sync $id sleep 1.5 key Escape
        sleep 1
    done
}

trial() {
    local arm=$1 mode=$2 n=$3 out since cpid qpid open i popup_mode check_args
    case $mode in
        none-escape) popup_mode=none; check_args=--escape ;;
        gone) popup_mode=gone; check_args=--gone ;;
        *) popup_mode=$mode; check_args="" ;;
    esac
    out=$W/runs/$arm/$mode-$n
    mkdir -p $out; chmod 777 $W/runs/$arm $out
    close_leftover_prompts
    hide_other_windows
    qvm-run -p --no-gui $DST 'rm -rf ~/QubesIncoming' > /dev/null 2>&1
    sleep 1
    since=$(date '+%Y-%m-%d %H:%M:%S')
    $XUSER python3 $W/prompt_check.py $SRC $out prompt $check_args > $out/check.out 2>&1 &
    cpid=$!
    sleep 0.5
    qvm-run -p --no-gui $SRC "DISPLAY=:0 python3 /home/user/popup.py $popup_mode" > $out/qube.log 2>&1 &
    qpid=$!
    wait $cpid
    sleep 3
    journalctl --since "$since" -u qubes-qrexec-policy-daemon --no-pager -o cat 2>&1 | grep -F -- "qubes.Filecopy" | grep -F -- "$SRC" > $out/policy.log
    qvm-run -p --no-gui $DST 'ls -1 ~/QubesIncoming/*/ 2> /dev/null' > $out/target-incoming.txt 2>&1
    open=$($XUSER timeout 5 xdotool search --name '^Operation execution$' 2> /dev/null | wc -l)
    echo "$arm/$mode-$n: $(tail -1 $out/check.out | cut -c1-900) | policy: $(grep -o -E 'allowed to [^ ]+|denied' $out/policy.log | tr '\n' ' ')| file in target: $(tr '\n' ' ' < $out/target-incoming.txt)| prompts open after the keys: $open"
    close_leftover_prompts
    for i in $(seq 1 30); do kill -0 $qpid 2> /dev/null || break; sleep 1; done
    if kill -0 $qpid 2> /dev/null; then
        echo "  the command in $SRC still runs 30 s after the cleanup: stopping it"
        kill $qpid 2> /dev/null
    fi
    wait $qpid 2> /dev/null
}

run_arm() {
    local arm=$1 n m
    stamp "arm $arm"
    agent_info
    for n in $(seq 1 $COVERED_TRIALS); do
        for m in before after gone; do trial $arm $m $n; done
    done
    for n in $(seq 1 $PLAIN_TRIALS); do
        trial $arm none $n
        trial $arm none-escape $n
    done
    echo "after all $arm trials:"
    agent_info
}

restore_pkg() {
    [ "$SWAPPED" = 1 ] || return 0
    install_pkg $STOCK_RPM
    restart_agent
    if [ -z "$(rpm -V qubes-core-qrexec)" ]; then echo "rpm -V qubes-core-qrexec: clean"; else echo "rpm -V qubes-core-qrexec: NOT CLEAN"; rpm -V qubes-core-qrexec; fi
    SWAPPED=0
}

teardown() {
    stamp teardown
    rm -rf $D/runs
    cp -a $W/runs $D/
    cp $W/agent.log $D/ 2> /dev/null
    rm -f $POLICY
    qvm-kill $SRC $DST > /dev/null 2>&1
    qvm-remove -f $SRC $DST
    rm -rf $W
    for q in $SRC $DST; do
        if qvm-check -q $q 2> /dev/null; then echo "$q STILL EXISTS"; else echo "$q removed"; fi
    done
    if [ -e $POLICY ]; then echo "$POLICY STILL THERE"; else echo "$POLICY removed"; fi
    echo "rpm -V qubes-core-qrexec: [$(rpm -V qubes-core-qrexec)]"
}

cleanup() {
    screen_restore
    restore_pkg
    [ "$STARTED" = 1 ] && echo "$(date -u +%FT%TZ) EXP-U50-01-FIX SWAP END: official $(rpm -q qubes-core-qrexec) installed (rpm -V clean: $([ -z "$(rpm -V qubes-core-qrexec)" ] && echo yes || echo NO)), policy agent pid $(agent_pid) running module sha256 $(sha256sum $AGENT_PY | cut -c1-12)$([ "$SCREEN_CHANGED" = 1 ] && echo ', screensaver state, do-not-disturb and the workspaces of other qubes windows restored') (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
    [ "$CREATED" = 1 ] && teardown
    stamp done
}

trap 'exit 143' TERM INT
trap cleanup EXIT
stamp "waiting for LOCK"
exec 8> /root/e2e/LOCK
flock -w 2700 8 || { echo "LOCK busy for 45 min, stopping"; exit 1; }
stamp "holding LOCK"
echo "$(date -u +%FT%TZ) EXP-U50-01-FIX SWAP START: qubes-core-qrexec 4.3.15 official -> 4.3.15 with the prompt fix -> official, policy agent restarted for each, notifications do-not-disturb and other qubes' windows on workspace 4 during the run; throwaway qubes $SRC and $DST, policy file $(basename $POLICY) (boot_id $(cat /proc/sys/kernel/random/boot_id), KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
STARTED=1
setup
exec 9> /root/e2e/LOCK.display
flock -w 1800 9 || { echo "LOCK.display busy for 30 min, stopping"; exit 1; }
stamp "holding LOCK and LOCK.display"
screen_on
restart_agent
run_arm stock
SWAPPED=1
install_pkg $FIX_RPM
restart_agent
run_arm fix
