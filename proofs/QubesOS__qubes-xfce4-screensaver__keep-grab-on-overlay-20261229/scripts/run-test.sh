#!/bin/sh
# Check that plugging in a monitor while the unlock dialog is open does not
# drop the keyboard and pointer grabs of xfce4-screensaver, and that the
# screen can still be unlocked afterwards.
#
# Needs an installed xfce4-screensaver, Xvfb, dbus-run-session, xrandr, xdotool,
# gcc and a PAM service "xfce4-screensaver" that accepts the password "secret"
# for the current user.
set -eu

here=$(cd "$(dirname "$0")" && pwd)
export DISPLAY=:77

wait_for () {
    # wait_for <description> <command...>: poll until the command succeeds
    description=$1
    shift
    tries=0
    until "$@"; do
        tries=$((tries + 1))
        if [ "$tries" -gt 200 ]; then
            echo "FAIL: timeout waiting for $description"
            cat "$log"
            exit 1
        fi
        sleep 0.05
    done
}

count () {
    grep -c "$1" "$log" || true
}

logged () {
    # logged <pattern> <minimum count>
    [ "$(count "$1")" -ge "$2" ]
}

if [ -z "${GRAB_TEST_WORK:-}" ]; then
    work=$(mktemp -d)
    gcc -Wall -Wextra -Werror -o "$work/probe-grab" "$here/probe-grab.c" -lX11
    Xvfb "$DISPLAY" -screen 0 1280x800x24 +extension RANDR >"$work/xvfb.log" 2>&1 &
    xvfb=$!
    trap 'kill $xvfb 2>/dev/null || true' EXIT
    log=$work/screensaver.log
    wait_for "Xvfb" xdpyinfo >/dev/null 2>&1
    GRAB_TEST_WORK=$work dbus-run-session -- "$0"
    exit $?
fi

work=$GRAB_TEST_WORK
log=$work/screensaver.log
xfce4-screensaver --debug >"$log" 2>&1 &
saver=$!
trap 'kill $saver 2>/dev/null || true' EXIT
wait_for "screensaver on D-Bus" xfce4-screensaver-command --query

xfce4-screensaver-command --lock
wait_for "locked windows" logged "Handling window map_event" 1
xdotool key shift
wait_for "unlock dialog" logged "dialog up changed: up" 1
"$work/probe-grab" | tee "$work/baseline.log"
grep -q "probe_kbd=AlreadyGrabbed" "$work/baseline.log"
echo "OK: the keyboard grab is held while the dialog is open"

# Plug in a second monitor; the dpi change makes the X server announce it
maps=$(count "Handling window map_event")
xrandr --setmonitor extra 640/169x800/211+0+0 none
xrandr --dpi 150
wait_for "dialog down" logged "Handling dialog down" 1
wait_for "new windows" logged "Handling window map_event" $((maps + 1))
"$work/probe-grab" | tee "$work/after-plug.log"

# The first grab change after the dialog closed must not be a move of the grab
# to a window that recreate_windows() destroys right away.
next=$(sed -n '/Handling dialog down/,$p' "$log" | grep -m1 -e "Moving devices grab" -e "Creating a Window")
echo "after the dialog closed: $next"
if echo "$next" | grep -q "Moving devices grab"; then
    echo "FAIL: the grab was moved to a window that is destroyed"
    exit 1
fi
grep -q "probe_kbd=AlreadyGrabbed probe_ptr=AlreadyGrabbed" "$work/after-plug.log"
echo "OK: grabs stayed held while the windows were recreated"

ups=$(count "dialog up changed: up")
xdotool key shift
wait_for "dialog after the monitor change" logged "dialog up changed: up" $((ups + 1))
echo "OK: the dialog opens again"
xdotool type --delay 20 "secret"
xdotool key Return
wait_for "unlock" sh -c "xfce4-screensaver-command --query | grep -q inactive"
echo "OK: unlocked"
