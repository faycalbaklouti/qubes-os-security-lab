#!/bin/bash
# #196: _NET_WORKAREA read offset. Nested Xephyr :17 shown on :0 (so the stock exit does not hit other qubes' guids on :0)
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-app"
VM=e2e-l2-app; S=$B/shots/196; mkdir -p $S $B/logs
hdr "qubes-gui-daemon#196 head bd2b839cbe81"
echo "-- temporary test tool: install Xephyr (removed at the end)"; rpm -Uvh /root/e2e/L2/extra/xorg-x11-server-Xephyr-21.1.23-3.fc41.x86_64.rpm 2>&1 | tail -1; rpm -q xorg-x11-server-Xephyr xorg-x11-server-Xorg
qvm-start $VM 2>/dev/null; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D"
X17(){ runuser -u user -- env DISPLAY=:17 "$@"; }
for build in gdmain gd196; do
  echo; echo "######## build $build"; gset $build
  asuser env LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so Xephyr :17 -ac -screen 800x560 -title "Xephyr-L2E-196 ($build)" -no-host-grab -noreset > $B/logs/196-xephyr-$build.log 2>&1 &
  XP=$!; sleep 5; echo "   Xephyr :17 pid $XP, shm.id.17: $(ls /var/run/qubes/shm.id.17 2>&1)"
  X17 timeout 5 xprop -root -f _NET_NUMBER_OF_DESKTOPS 32c -set _NET_NUMBER_OF_DESKTOPS 1
  X17 timeout 5 xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 0
  X17 timeout 5 xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,800,560
  echo "-- :17 root before:"; X17 timeout 5 xprop -root _NET_CURRENT_DESKTOP _NET_WORKAREA | sed 's/^/   /'
  pkill -f "qubes-guid -N $VM "; sleep 1
  runuser -u user -- env DISPLAY=:17 /usr/bin/qubes-guid -f -N $VM -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.$D -d $D > $B/logs/196-guid-$build.log 2>&1 &
  G=$!; sleep 4
  qvm-run -q $VM 'xterm -geometry 50x8+40+40 -title L2E-196 -e "echo qube window; sleep 40"' & sleep 6
  echo "-- qubes-guid pid $G alive: $(kill -0 $G 2>/dev/null && echo yes || echo no); qube windows on :17: $(X17 timeout 5 xdotool search --name L2E-196 | wc -l)"
  bash $B/shot.sh $S/196-$build-1-before-change.png "Xephyr-L2E-196"
  echo "-- set _NET_CURRENT_DESKTOP=2 while _NET_WORKAREA has only 1 entry (a window-manager bug state)"
  X17 timeout 5 xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2; sleep 3
  echo "-- qubes-guid pid $G alive: $(kill -0 $G 2>/dev/null && echo yes || echo no); qube windows on :17: $(X17 timeout 5 xdotool search --name L2E-196 | wc -l)"
  bash $B/shot.sh $S/196-$build-2-after-change.png "Xephyr-L2E-196"
  echo "-- set a valid state again (3 desktops, current 2)"
  X17 timeout 5 xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,800,560,0,0,800,560,0,30,800,530; sleep 2
  echo "-- qubes-guid alive: $(kill -0 $G 2>/dev/null && echo yes || echo no)"
  echo "-- qubes-guid stderr:"; sed 's/^/   /' $B/logs/196-guid-$build.log | tail -8
  kill $G 2>/dev/null; pkill -f "Xephyr :17"; sleep 1; wait
done
echo; echo "######## regression on the real :0 xfwm4 session with the PR build (guid started by qvm-start-daemon)"
pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM; sleep 3
GP=$(pgrep -f "qubes-guid -N $VM" | head -1); echo "guid pid $GP exe sha $(sha256sum /proc/$GP/exe | cut -c1-16)"
asuser timeout 5 wmctrl -d
WA0=$(asuser timeout 5 xprop -root _NET_WORKAREA); echo "$WA0"
qvm-run -q $VM 'xterm -geometry 60x10+100+100 -title L2E-196-regress -e "sleep 60"' & sleep 6
W=$(asuser timeout 5 xdotool search --name L2E-196-regress | head -1)
NDESK=$(asuser timeout 5 xprop -root _NET_NUMBER_OF_DESKTOPS | awk '{print $3}')
if [ "$NDESK" -gt 1 ]; then for d in 1 0; do asuser timeout 5 wmctrl -s $d; sleep 1; echo "switched to desktop $d, guid alive: $(kill -0 $GP && echo yes)"; done; fi
asuser timeout 5 wmctrl -i -r $W -b add,maximized_vert,maximized_horz; sleep 2
echo "   maximized geometry: $(asuser timeout 5 xdotool getwindowgeometry $W | tr '\n' ' ')"
bash $B/shot.sh $S/196-regress-maximized-gd196.png
asuser timeout 5 wmctrl -i -r $W -b remove,maximized_vert,maximized_horz
echo "guid alive at end: $(kill -0 $GP && echo yes || echo no)"; wait
restore_stock
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM
pkill -f "Xephyr :17"; rpm -e xorg-x11-server-Xephyr && echo "Xephyr removed: $(rpm -q xorg-x11-server-Xephyr)"
