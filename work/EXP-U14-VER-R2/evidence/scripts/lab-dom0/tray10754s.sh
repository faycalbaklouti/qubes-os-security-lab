#!/bin/bash
# tray10754s.sh <tag>: qubes-issues#10754 as written, in the real Qubes Devices widget of the panel:
# a new qube is made a disposable template through its Qube Settings window (t05.py), then the
# widget menu is opened with real pointer input (xdotool; every event is logged with a UTC
# timestamp). Screenshots are full-screen captures taken by the host. Lane EXP-U14-VER-R2.
set -u
TAG=$1; D=/root/completion-20261212/EXP-U14-VER-R2; S=/home/user/exp-u14-r2-shots; U=/home/user/exp-u14-r2
shot() {
  echo -n "$1" > $S/REQ.tmp; chown user:user $S/REQ.tmp; mv $S/REQ.tmp $S/REQ
  for i in $(seq 1 200); do [ -e $S/REQ ] || break; sleep 0.3; done
  if [ -e $S/REQ ]; then rm -f $S/REQ; echo "  [screenshot $1.png NOT taken]"; else echo "  [full-screen screenshot] $1.png"; fi
}
ev() { echo "$(date -u +%FT%T.%3NZ) $TAG xdotool $*" >> $D/re/tray10754s-events.log; echo "  xdotool $*"; $D/u.sh xdotool "$@"; }
open_menu() {
  W=$($D/u.sh xdotool search --onlyvisible --name '^qui-devices$' | head -1)
  eval "$($D/u.sh xdotool getwindowgeometry --shell $W)"
  PX=$((X + WIDTH / 2)); PY=$((Y + HEIGHT / 2))
  echo "  devices tray icon: window $W at $X,$Y size ${WIDTH}x${HEIGHT}"
  ev mousemove $PX $PY click 1; sleep 2
  ev mousemove $((PX - 65)) 60 mousemove $((PX - 165)) 94; sleep 2.5
}
close_menu() { ev key Escape; sleep 0.5; ev key Escape; sleep 1; }
N=e2e-u14-dvm5
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-desktop-linux-manager qubes-manager python3-qubesadmin qubes-core-dom0
qvm-check -q $N 2>/dev/null && qvm-remove -f $N >/dev/null 2>&1
echo "\$ systemctl --user restart qubes-widget@qui-devices    # as user: the panel widget runs the installed package"
$D/u.sh systemctl --user daemon-reload; $D/u.sh systemctl --user restart qubes-widget@qui-devices.service; sleep 14
echo "  widget process: $(pgrep -af '/usr/bin/qui-devices' | cut -c1-60)"
echo "\$ qvm-create --class AppVM --template fedora-44-xfce --label gray $N"
qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 $N
sleep 3
echo "-- before the Settings step: open the widget menu and the submenu of the first device"
open_menu; shot tray10754s-$TAG-1-new-qube-not-yet-a-template; close_menu
echo "\$ t05.py $N    # as user: Qube Settings, Advanced, tick 'Disposable template', OK"
$D/u.sh python3 $U/t05.py $N 2>&1 | grep -v "^$\|QStandardPaths\|qt.qpa" | sed 's/^/  /'
echo "\$ qvm-prefs $N template_for_dispvms"; qvm-prefs $N template_for_dispvms | sed 's/^/  /'
sleep 4
echo "-- after the Settings step: open the same submenu again"
open_menu; shot tray10754s-$TAG-2-after-settings-window; close_menu
qvm-remove -f $N >/dev/null 2>&1
