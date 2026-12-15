#!/bin/bash
# tray.sh <tag>: the real Qubes Devices widget in the panel, before and after a refused
# removal of a disposable template. Pointer input is real (xdotool), every event is
# logged with a UTC timestamp; screenshots are full-screen captures taken by the host.
set -u
TAG=$1; D=/root/completion-20261212/EXP-U14-ver; S=/home/user/exp-u14-ver-shots
shot() {
  echo -n "$1" > $S/REQ.tmp; chown user:user $S/REQ.tmp; mv $S/REQ.tmp $S/REQ
  for i in $(seq 1 200); do [ -e $S/REQ ] || break; sleep 0.3; done
  if [ -e $S/REQ ]; then rm -f $S/REQ; echo "  [screenshot $1.png NOT taken]"; else echo "  [full-screen screenshot] $1.png"; fi
}
ev() { echo "$(date -u +%FT%T.%3NZ) $TAG xdotool $*" >> $D/tray-events.log; echo "  xdotool $*"; $D/u.sh xdotool "$@"; }
open_menu() {
  W=$($D/u.sh xdotool search --onlyvisible --name '^qui-devices$' | head -1)
  eval "$($D/u.sh xdotool getwindowgeometry --shell $W)"
  PX=$((X + WIDTH / 2)); PY=$((Y + HEIGHT / 2))
  echo "  devices tray icon: window $W at $X,$Y size ${WIDTH}x${HEIGHT}"
  ev mousemove $PX $PY click 1; sleep 2
  ev mousemove $((PX - 65)) 60 mousemove $((PX - 165)) 94; sleep 2.5
}
close_menu() { ev key Escape; sleep 0.5; ev key Escape; sleep 1; }
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-desktop-linux-manager
qvm-check -q e2e-u14-dvm1 2>/dev/null || { echo "\$ qvm-create --class AppVM --template fedora-44-xfce --label gray e2e-u14-dvm1"; qvm-create --class AppVM --template fedora-44-xfce --label gray e2e-u14-dvm1; }
echo "\$ qvm-prefs e2e-u14-dvm1 template_for_dispvms True"; qvm-prefs e2e-u14-dvm1 template_for_dispvms True
echo "\$ qvm-prefs e2e-u14-a default_dispvm e2e-u14-dvm1"; qvm-prefs e2e-u14-a default_dispvm e2e-u14-dvm1
echo "\$ systemctl --user restart qubes-widget@qui-devices    # as user: the panel widget runs the installed package"
$D/u.sh systemctl --user daemon-reload; $D/u.sh systemctl --user restart qubes-widget@qui-devices.service; sleep 14
echo "  widget process: $(pgrep -af '/usr/bin/qui-devices' | cut -c1-60)"
echo "-- open the widget menu and the submenu of the first device"
open_menu; shot tray-$TAG-1-before-removal; close_menu
echo "\$ qvm-remove -f e2e-u14-dvm1"; qvm-remove -f e2e-u14-dvm1 2>&1 | sed 's/^/  /'
echo "\$ qvm-check e2e-u14-dvm1"; qvm-check e2e-u14-dvm1 2>&1 | sed 's/^/  /'
sleep 4
echo "-- open the same submenu again"
open_menu; shot tray-$TAG-2-after-refused-removal; close_menu
echo "\$ qvm-prefs --default e2e-u14-a default_dispvm; qvm-remove -f e2e-u14-dvm1"
qvm-prefs --default e2e-u14-a default_dispvm; qvm-remove -f e2e-u14-dvm1 2>&1 | sed 's/^/  /'
