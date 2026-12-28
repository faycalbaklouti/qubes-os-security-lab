#!/bin/bash
# Run xfwm4_constrain_test against one xfwm4 binary on five virtual layouts:
#   single       Xvfb, one 1280x800 monitor, 31 px top panel
#   multi        Xorg dummy, two 1920x1080 monitors
#   mixed        Xorg dummy, 1920x1080 on the left, 1280x720 on the right
#   mixed-rev    Xorg dummy, 1280x720 on the left, 1920x1080 on the right
#   multi-panel  Xorg dummy, two 1920x1080 monitors, 31 px top panel on the left one
#
# Usage: run-tests.sh <xfwm4 binary> <output prefix>
set -u

XFWM4="$1"
OUT="$2"
TEST_BIN="${TEST_BIN:-/work/tests/xfwm4_constrain_test}"
XORG_CONF="$(cd "$(dirname "$0")" && pwd)/xorg-dummy.conf"
SANITIZER_ENV="ASAN_OPTIONS=detect_leaks=0 UBSAN_OPTIONS=print_stacktrace=1"

stop_all() {
    local p comm
    for p in /proc/[0-9]*; do
        comm="$(cat "$p/comm" 2>/dev/null)"
        case "$comm" in
            Xorg|Xvfb|xfwm4|xfconfd|dbus-daemon)
                kill -9 "$(basename "$p")" 2>/dev/null || true
                ;;
        esac
    done
    rm -f /tmp/.X90-lock /tmp/.X11-unix/X90 /tmp/.X91-lock /tmp/.X11-unix/X91
}

wait_for() {
    local _
    for _ in $(seq 1 100); do
        "$@" >/dev/null 2>&1 && return 0
        sleep 0.1
    done
    return 1
}

wm_running() {
    xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id"
}

start_wm() {
    DBUS_SESSION_BUS_ADDRESS="$(dbus-daemon --session --fork --print-address=1)"
    export DBUS_SESSION_BUS_ADDRESS
    /usr/lib64/xfce4/xfconf/xfconfd > /tmp/xfconfd.log 2>&1 &
    disown
    wait_for xfconf-query -c xfwm4 -l
    env $SANITIZER_ENV "$XFWM4" > "${OUT}-$1-xfwm4.log" 2>&1 &
    disown
    wait_for wm_running
}

run_test() {
    local name="$1"

    env $SANITIZER_ENV "$TEST_BIN" "$name" > "${OUT}-${name}.log" 2>&1
    echo $? > "${OUT}-${name}.rc"
}

start_dummy_layout() {
    Xorg :91 -config "$XORG_CONF" -noreset -logfile /tmp/Xorg-91.log > /tmp/Xorg-91.out 2>&1 &
    disown
    DISPLAY=:91 wait_for xprop -root
    export DISPLAY=:91
}

# two_monitors <framebuffer> <mode of DUMMY0> <x of DUMMY1> <mode of DUMMY1>
two_monitors() {
    xrandr --fb "$1"
    xrandr --addmode DUMMY0 "$2"
    xrandr --addmode DUMMY1 "$4"
    xrandr --output DUMMY0 --mode "$2" --pos 0x0
    xrandr --output DUMMY1 --mode "$4" --pos "$3"x0
    xrandr --fb "$1"
    xrandr --listmonitors > /dev/null
}

trap stop_all EXIT
stop_all

Xvfb :90 -screen 0 1280x800x24 -nolisten tcp > /tmp/xvfb-90.log 2>&1 &
disown
DISPLAY=:90 wait_for xprop -root
export DISPLAY=:90
start_wm single
run_test single
stop_all

for layout in "multi 3840x1080 1920x1080 1920 1920x1080" \
              "mixed 3200x1080 1920x1080 1920 1280x720" \
              "mixed-rev 3200x1080 1280x720 1280 1920x1080" \
              "multi-panel 3840x1080 1920x1080 1920 1920x1080"; do
    set -- $layout
    start_dummy_layout
    two_monitors "$2" "$3" "$4" "$5"
    start_wm "$1"
    run_test "$1"
    stop_all
done

status=0
for name in single multi mixed mixed-rev multi-panel; do
    rc="$(cat "${OUT}-${name}.rc")"
    echo "=== ${name} layout: exit ${rc} ==="
    cat "${OUT}-${name}.log"
    [ "$rc" -eq 0 ] || status=1
done
exit "$status"
