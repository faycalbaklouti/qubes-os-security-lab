#!/bin/bash
# End-to-end check for the qubes-gui-daemon MapNotify fix on a real Qubes OS
# 4.3 dom0 with a real X display. Throwaway qube e2e-l1b-gui only; nothing in
# dom0 is installed or replaced: the test binaries live in /root/e2e/l1b and
# are started by hand with the same arguments the stock qubes-guid had.
#
# In the qube, the GUI agent runs with vchanlog.so (LD_PRELOAD), which copies
# every byte the agent reads from dom0 into /run/vchan-rx.bin. A tray icon in
# the qube makes dom0 dock and map its window, which sends MSG_MAP from
# process_xevent_mapnotify(). parse_msg_map.py prints the fields received.
#
# runs:  stock = /usr/bin/qubes-guid from the installed package
#        fix   = qubes-guid built from the fix branch
#        main  = qubes-guid built from upstream main (same build setup as fix)
set -u
GUI=e2e-l1b-gui
TPL=fedora-44-xfce
D=/root/e2e/l1b
cd "$D" || exit 1
# binaries and screenshots go through a directory the desktop user can read and write
X=/tmp/e2e-l1b
rm -rf "$X"; mkdir -m 0777 "$X"
cp qubes-guid.fix qubes-guid.main shot.py start_gui.py "$X"/; chmod 0755 "$X"/qubes-guid.* "$X"/*.py

say() { printf '\n### %s\n' "$*"; }
inq() { local u=$1 vm=$2; shift 2; qvm-run -q -p --no-gui -u "$u" "$vm" "$*"; }
cleanup() {
    pkill -f "qubes-guid.* -N $GUI( |$)"
    qvm-kill "$GUI" >/dev/null 2>&1; qvm-remove -f "$GUI" >/dev/null 2>&1
}
trap cleanup EXIT
cleanup

say "environment"
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
rpm -q qubes-gui-daemon qubes-core-dom0 xen-runtime xfce4-panel
uname -r; date -u
sha256sum /usr/bin/qubes-guid qubes-guid.main qubes-guid.fix vchanlog.so

qvm-create -q -C AppVM -t "$TPL" -l orange --prop netvm='' --prop memory=800 --prop maxmem=800 "$GUI"
qvm-start -q "$GUI" || { echo "START FAILED"; exit 1; }
sleep 5
# the desktop session's X environment, taken from its panel
PPID_PANEL=$(pgrep -x xfce4-panel | head -1)
GUSER=$(ps -o user= -p "$PPID_PANEL" | tr -d ' ')
XENV="DISPLAY=:0 XAUTHORITY=$(tr '\0' '\n' < /proc/$PPID_PANEL/environ | sed -n 's/^XAUTHORITY=//p')"
echo "desktop user $GUSER, $XENV"
# no GUI daemon watcher runs on this host, so start the stock qubes-guid the
# normal way and reuse its exact arguments for the test binaries
echo "\$ python3 start_gui.py $GUI   (as $GUSER; qvm-start-daemon's start_gui())"
sudo -u "$GUSER" env $XENV python3 "$X/start_gui.py" "$GUI"
sleep 3
GPID=$(pgrep -f "qubes-guid.* -N $GUI( |$)" | head -1)
[ -n "$GPID" ] || { echo "no qubes-guid for $GUI"; pgrep -af qubes-guid; exit 1; }
ARGS=$(tr '\0' ' ' < /proc/$GPID/cmdline | cut -d' ' -f2-)
echo "stock qubes-guid pid $GPID: $(tr '\0' ' ' < /proc/$GPID/cmdline)"
echo "\$ xset q | grep -A2 'Screen Saver\|DPMS'"
sudo -u "$GUSER" env $XENV xset q | grep -A2 -E 'Screen Saver|DPMS is'
pgrep -a xfce4-screensav || echo "xfce4-screensaver not running"
inq root "$GUI" 'rpm -q qubes-gui-agent'

say "install the capture shim in the qube (agent restarted once)"
inq root "$GUI" 'cat > /usr/local/lib/vchanlog.so' < vchanlog.so
inq root "$GUI" 'mkdir -p /run/systemd/system/qubes-gui-agent.service.d && printf "[Service]\nEnvironment=LD_PRELOAD=/usr/local/lib/vchanlog.so VCHANLOG=/run/vchan-rx.bin\n" > /run/systemd/system/qubes-gui-agent.service.d/l1b.conf && systemctl daemon-reload && systemctl restart qubes-gui-agent && sleep 3 && systemctl is-active qubes-gui-agent && grep -c vchanlog /proc/$(pgrep -x qubes-gui | head -1)/maps'

tray_py='
import gi, sys
gi.require_version("Gtk", "3.0")
from gi.repository import Gtk, GLib
icon = Gtk.StatusIcon.new_from_icon_name("dialog-information")
icon.set_tooltip_text("e2e tray icon")
GLib.timeout_add_seconds(int(sys.argv[1]), Gtk.main_quit)
Gtk.main()'
printf '%s\n' "$tray_py" > tray.py
inq root "$GUI" 'cat > /usr/local/bin/l1b-tray.py' < tray.py

run() { # $1 label, $2 qubes-guid binary
    local label=$1 bin=$2
    say "run: $label ($bin)"
    pkill -f "qubes-guid.* -N $GUI( |$)" ; sleep 2
    inq root "$GUI" ': > /run/vchan-rx.bin'
    echo "\$ $bin $ARGS   (as $GUSER)"
    sudo -u "$GUSER" env $XENV "$bin" $ARGS
    sleep 4
    pgrep -af "qubes-guid.* -N $GUI( |$)" | cut -c1-80
    local i tp
    for i in 1 2 3 4 5; do
        echo "\$ qvm-run -u user $GUI 'python3 /usr/local/bin/l1b-tray.py 6'   (tray icon $i of 5)"
        qvm-run -q --no-gui -u user "$GUI" 'env DISPLAY=:0 python3 /usr/local/bin/l1b-tray.py 6' &
        tp=$!
        sleep 4
        [ "$i" = 1 ] && sudo -u "$GUSER" env $XENV python3 "$X/shot.py" "$X/shot-$label-tray.png"
        wait $tp
    done
    echo "regression: open a normal window"
    qvm-run -q --no-gui -u user "$GUI" 'env DISPLAY=:0 xfce4-terminal --title=l1b-regression-window --hold -e "echo normal window works"' &
    local rp=$!
    sleep 6
    echo "\$ xdotool search --name l1b-regression-window getwindowname"
    sudo -u "$GUSER" env $XENV xdotool search --name l1b-regression-window getwindowname %@
    sudo -u "$GUSER" env $XENV python3 "$X/shot.py" "$X/shot-$label-window.png"
    inq root "$GUI" 'pkill -f l1b-regression-window' ; wait $rp
    inq root "$GUI" 'cat /run/vchan-rx.bin' > "rx-$label.bin"
    echo "\$ python3 parse_msg_map.py rx-$label.bin"
    python3 parse_msg_map.py "rx-$label.bin"
}

run stock /usr/bin/qubes-guid
run fix "$X/qubes-guid.fix"
run main "$X/qubes-guid.main"
run stock2 /usr/bin/qubes-guid
run fix2 "$X/qubes-guid.fix"

say "end: stop the test qubes-guid; the qube is removed on exit"
pkill -f "qubes-guid.* -N $GUI( |$)" ; sleep 1
echo "\$ xset q | grep -A2 'Screen Saver\|DPMS'"
sudo -u "$GUSER" env $XENV xset q | grep -A2 -E 'Screen Saver|DPMS is'
cp "$X"/shot-*.png "$D"/ && rm -rf "$X"
say "done $(date -u)"
