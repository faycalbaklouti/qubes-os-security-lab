set -u
D=/root/rvtest
K=$D/kit
LOGS=$D/logs
P=rvtest
WHO=rvtest.WhoAmI
TPL=fedora-44-xfce
NOTE=/home/user/note.txt
XROOT="env DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0"
XUSER="sudo -u user env DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
LOCKD=0
DISPD=0

ts() { date -u +%FT%TZ; }
swaplog() { echo "$(ts) $*" >> /root/SWAP.log; }

lock_main() {
    if [ "$LOCKD" = 0 ]; then
        exec 9< /root/LOCK
        flock -w 3600 9 || { echo "LOCK TIMEOUT"; exit 1; }
    fi
    LOCKD=$((LOCKD + 1))
}
unlock_main() {
    LOCKD=$((LOCKD - 1))
    if [ "$LOCKD" = 0 ]; then flock -u 9; exec 9<&-; fi
}
lock_display() {
    if [ "$DISPD" = 0 ]; then
        exec 8< /root/LOCK.display
        flock -w 3600 8 || { echo "LOCK.display TIMEOUT"; exit 1; }
    fi
    DISPD=$((DISPD + 1))
}
unlock_display() {
    DISPD=$((DISPD - 1))
    if [ "$DISPD" = 0 ]; then flock -u 8; exec 8<&-; fi
}

quiet_host() {
    local i
    for i in $(seq 90); do
        pgrep -af '(qvm-create|qvm-clone|qvm-backup-restore|qvm-template|qvm-start|qvm-remove)( |$)' \
            | grep -v "$P" | grep -q . || return 0
        sleep 2
    done
    echo "WARNING: other work on this machine keeps creating or starting qubes"
}

header() {
    echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(ts)"
    echo "$(cat /etc/qubes-release), Xen $(xl info | awk '/xen_version/{print $3}'), dom0 kernel $(uname -r), KSM run=$(cat /sys/kernel/mm/ksm/run)"
    rpm -q qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0 qubes-core-dom0
    sha256sum /usr/lib/python3*/site-packages/qrexec/policy/parser.py
    sha256sum "/etc/qubes/policy.d/29-$P.policy"
    echo "policy daemon lines below: only those naming a $P-* qube, without the qubes' own periodic qubes.Notifications and qubes.GetDate+nanoseconds calls"
    echo
}

install_policy() {
    local tmp
    printf '#!/bin/sh\necho "ran-in=dom0 source-seen=$QREXEC_REMOTE_DOMAIN"\n' > "/etc/qubes-rpc/$WHO"
    chmod 755 "/etc/qubes-rpc/$WHO"
    tmp=$(mktemp -d)
    mkdir "$tmp/policy.d"
    cp -a /etc/qubes/policy.d/. "$tmp/policy.d/"
    sed -e "s/@P@/$P/g" -e "s/@WHO@/$WHO/g" -e "s/@DROPUUID@/$(qvm-prefs "$P-drop-remote" uuid)/g" \
        "$K/policy.in" > "$tmp/policy.d/29-$P.policy"
    qubes-policy-lint "$tmp/policy.d/29-$P.policy"
    echo "policy lint exit code $?"
    install -m 644 "$tmp/policy.d/29-$P.policy" "/etc/qubes/policy.d/29-$P.policy"
    rm -rf "$tmp"
    ls -la "/etc/qubes/policy.d/29-$P.policy" "/etc/qubes-rpc/$WHO"
}

mark() {
    MARK="PR263 CASE $1 BEGIN $(date +%s%N)"
    MARK_T=$(date +%s)
    logger -t pr263 "$MARK"
    timeout 60 qvm-run -q -u root --no-gui "$P-relay" "logger -t pr263 '$MARK'" < /dev/null
}

show_logs() {
    sleep 1
    echo "  dom0 policy daemon:"
    journalctl --since "@$MARK_T" --no-pager -o cat \
        | awk -v m="$MARK" 'index($0, m) {f = 1; next} f' \
        | grep -E '^qrexec: ' | grep -F "$P-" \
        | grep -v -e 'qubes\.Notifications+' -e 'qubes\.GetDate+nanoseconds' | sed 's/^/    /'
    echo "  relay qube executed:"
    timeout 60 qvm-run -q -p -u root --no-gui "$P-relay" \
        "journalctl -b --no-pager -o cat | awk -v m='$MARK' 'index(\$0, m) {f = 1; next} f' | grep -o 'executed: .*QUBESRPC [^ ]* [^ ]*' | grep -F 'QUBESRPC test.Relay' || echo '(no transport call)'" \
        < /dev/null | sed 's/^/    /'
    echo
}

run_case() {
    local label=$1 src=$2
    shift 2
    mark "$label"
    echo "### $label"
    echo "  [$src]\$ $*"
    timeout 180 qvm-run -q -p --no-gui "$src" "$*; echo \"exit code \$?\"" < /dev/null 2>&1 | tr '\r' '\n' | sed -e '/^$/d' -e 's/^/    /'
    show_logs
}

clear_incoming() {
    local q
    for q in "$P-vault" "$P-drop"; do
        timeout 60 qvm-run -q --no-gui "$q" 'rm -rf /home/user/QubesIncoming' < /dev/null
    done
}
show_incoming() {
    local q
    echo "  where the file landed:"
    for q in "$P-vault" "$P-drop"; do
        echo "    [$q]\$ find /home/user/QubesIncoming -type f"
        timeout 60 qvm-run -q -p --no-gui "$q" 'find /home/user/QubesIncoming -type f 2>/dev/null | sed "s/^/      /"; true' < /dev/null
    done
    echo
}

prompt_windows() { $XROOT timeout 5 xdotool search --onlyvisible --name '^Operation execution$' 2> /dev/null; }

saver_off() {
    SAVER_BEFORE=$($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)
    echo "screen saver before: $SAVER_BEFORE"
    $XUSER timeout 5 xfce4-screensaver-command --deactivate > /dev/null 2>&1
    ( while true; do $XUSER timeout 5 xfce4-screensaver-command --poke > /dev/null 2>&1; sleep 20; done ) 8<&- 9<&- &
    POKER=$!
    sleep 2
    echo "screen saver during the run: $($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)"
}
saver_restore() {
    kill "$POKER" 2> /dev/null
    case "$SAVER_BEFORE" in
        *"is active"*) $XUSER timeout 5 xfce4-screensaver-command --activate > /dev/null 2>&1 ;;
    esac
    sleep 1
    echo "screen saver after: $($XUSER timeout 5 xfce4-screensaver-command --query 2>&1 | head -1)"
}

gui_case() {
    local run=$1 label=$2 typed=$3 files=$4 wid i tries
    shift 4
    local out=$LOGS/$run/$label.out shot=$LOGS/$run/$label.png
    if [ -n "$(prompt_windows)" ]; then
        echo "### $label"
        echo "  NOT RUN: a prompt window is already open on the dom0 screen: [$(prompt_windows | tr '\n' ' ')]"
        return 1
    fi
    [ "$files" = yes ] && clear_incoming
    mark "$label"
    rm -f "$out"
    ( setsid nohup bash -c "timeout 150 qvm-run -q -p --no-gui $P-work '$*; echo exit code \$?' < /dev/null > $out 2>&1" > /dev/null 2>&1 < /dev/null 8<&- 9<&- & )
    wid=""
    for i in $(seq 60); do
        wid=$(prompt_windows | head -1)
        [ -n "$wid" ] && break
        sleep 1
    done
    echo "### $label"
    echo "  [$P-work]\$ $*"
    if [ -z "$wid" ]; then
        echo "  [dom0 prompt] NO PROMPT WINDOW after 60 s"
    else
        $XROOT timeout 10 xdotool windowactivate --sync "$wid" 2> /dev/null
        sleep 1.5
        $XROOT timeout 10 xdotool key --clearmodifiers ctrl+a
        $XROOT timeout 30 xdotool type --clearmodifiers --delay 90 "$typed"
        sleep 2
        $XROOT timeout 20 python3 "$K/shot.py" "$shot" | sed 's/^/  [dom0 screen] /'
        tries=0
        while [ -n "$(prompt_windows)" ] && [ "$tries" -lt 3 ]; do
            $XROOT timeout 10 xdotool key --clearmodifiers Return
            tries=$((tries + 1))
            sleep 2
        done
        echo "  [dom0 prompt] target typed: $typed, then Enter (pressed $tries time(s))"
        if [ -n "$(prompt_windows)" ]; then
            echo "  [dom0 prompt] STILL OPEN, closing it with Escape"
            $XROOT timeout 10 xdotool key --clearmodifiers Escape
        fi
    fi
    for i in $(seq 100); do grep -q 'exit code' "$out" 2> /dev/null && break; sleep 1; done
    tr '\r' '\n' < "$out" | sed -e '/^$/d' -e 's/^/    /'
    show_logs
    [ "$files" = yes ] && show_incoming
    true
}
