#!/bin/bash
# tray10754.sh <tag>: the steps of qubes-issues#10754 in the real Qubes Devices widget of the panel.
# Pointer input is real (xdotool), every event is logged with a UTC timestamp; screenshots are
# full-screen captures taken by the host.
set -u
TAG=$1; D=/root/completion-20261212/EXP-U14-VER-R2; S=/home/user/exp-u14-r2-shots
shot() {
  echo -n "$1" > $S/REQ.tmp; chown user:user $S/REQ.tmp; mv $S/REQ.tmp $S/REQ
  for i in $(seq 1 200); do [ -e $S/REQ ] || break; sleep 0.3; done
  if [ -e $S/REQ ]; then rm -f $S/REQ; echo "  [screenshot $1.png NOT taken]"; else echo "  [full-screen screenshot] $1.png"; fi
}
ev() { echo "$(date -u +%FT%T.%3NZ) $TAG xdotool $*" >> $D/tray10754-events.log; echo "  xdotool $*"; $D/u.sh xdotool "$@"; }
open_menu() {
  W=$($D/u.sh xdotool search --onlyvisible --name '^qui-devices$' | head -1)
  eval "$($D/u.sh xdotool getwindowgeometry --shell $W)"
  PX=$((X + WIDTH / 2)); PY=$((Y + HEIGHT / 2))
  echo "  devices tray icon: window $W at $X,$Y size ${WIDTH}x${HEIGHT}"
  ev mousemove $PX $PY click 1; sleep 2
  ev mousemove $((PX - 65)) 60 mousemove $((PX - 165)) 94; sleep 2.5
}
close_menu() { ev key Escape; sleep 0.5; ev key Escape; sleep 1; }
mk() {
  echo "\$ qvm-create --class AppVM --template fedora-44-xfce --label gray $1"
  qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= --property memory=400 --property maxmem=400 --property qrexec_timeout=600 $1
  echo "\$ qvm-prefs $1 template_for_dispvms True"; qvm-prefs $1 template_for_dispvms True
}
echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
rpm -q qubes-desktop-linux-manager python3-qubesadmin qubes-core-dom0
for q in e2e-u14-dvm3 e2e-u14-dvm4; do qvm-check -q $q 2>/dev/null && qvm-remove -f $q >/dev/null 2>&1; done
echo "\$ systemctl --user restart qubes-widget@qui-devices    # as user: the panel widget runs the installed package"
$D/u.sh systemctl --user daemon-reload; $D/u.sh systemctl --user restart qubes-widget@qui-devices.service; sleep 14
echo "  widget process: $(pgrep -af '/usr/bin/qui-devices' | cut -c1-60)"
mk e2e-u14-dvm3; mk e2e-u14-dvm4; sleep 4
echo "-- open the widget menu and the submenu of the first device"
open_menu; shot tray10754-$TAG-1-two-new-templates; close_menu
echo "\$ qvm-start e2e-u14-dvm3"; qvm-start e2e-u14-dvm3 2>&1 | sed 's/^/  /'
echo "\$ qvm-shutdown --wait e2e-u14-dvm3"; qvm-shutdown --wait e2e-u14-dvm3 2>&1 | sed 's/^/  /'
echo "\$ qvm-remove -f e2e-u14-dvm4"; qvm-remove -f e2e-u14-dvm4 2>&1 | sed 's/^/  /'
echo "\$ qvm-check e2e-u14-dvm3; qvm-check e2e-u14-dvm4"; qvm-check e2e-u14-dvm3 2>&1 | sed 's/^/  /'; qvm-check e2e-u14-dvm4 2>&1 | sed 's/^/  /'
echo "\$ qvm-ls --raw-data --fields NAME,STATE e2e-u14-dvm3"; qvm-ls --raw-data --fields NAME,STATE e2e-u14-dvm3 | sed 's/^/  /'
sleep 4
echo "-- open the same submenu again"
open_menu; shot tray10754-$TAG-2-after-start-shutdown-and-removal; close_menu
qvm-remove -f e2e-u14-dvm3 >/dev/null 2>&1
