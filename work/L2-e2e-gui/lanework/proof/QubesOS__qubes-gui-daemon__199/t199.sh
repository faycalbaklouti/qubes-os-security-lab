#!/bin/bash
# #199 shmoverride without privcmd: dom0 X server (nested Xephyr :18 with shmoverride preloaded, like the dom0 Xorg wrapper)
# whose process cannot open /dev/xen/privcmd (private mount namespace binds a mode-000 file over it), qube window via grant refs
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-app"
VM=e2e-l2-app; S=$B/shots/199; mkdir -p $S $B/logs
hdr "qubes-gui-daemon#199 head 5d74d55e743f"
echo "-- temporary test tool: install Xephyr (removed at the end)"; rpm -Uvh $B/extra/xorg-x11-server-Xephyr-21.1.23-3.fc41.x86_64.rpm 2>&1 | tail -1; rpm -q xorg-x11-server-Xephyr
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D"
touch /run/l2e-noprivcmd; chmod 000 /run/l2e-noprivcmd
xeph(){ # $1 tag, $2 noprivcmd|privcmd
  local pre=""; [ "$2" = noprivcmd ] && pre="mount --bind /run/l2e-noprivcmd /dev/xen/privcmd;"
  unshare -m --propagation private bash -c "$pre runuser -u user -- sh -c 'ls -la /dev/xen/privcmd; head -c0 < /dev/xen/privcmd && echo privcmd-open-ok || echo privcmd-open-denied; exec env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so Xephyr :18 -ac -screen 800x560 -title \"Xephyr-L2E-199 ($1)\" -no-host-grab -noreset'" > $B/logs/199-xephyr-$1.log 2>&1 &
  sleep 5; echo "   Xephyr :18 ($2): $(head -2 $B/logs/199-xephyr-$1.log | tr '\n' ' ') shm.id.18: $(ls /var/run/qubes/shm.id.18 2>&1 | cut -c1-60)"
}
run_case(){ # $1 tag $2 mode
  xeph $1 $2
  pkill -f "qubes-guid -N $VM "; sleep 1
  runuser -u user -- env DISPLAY=:18 /usr/bin/qubes-guid -f -N $VM -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.$D -d $D > $B/logs/199-guid-$1.log 2>&1 &
  G=$!; sleep 4
  qvm-run -q $VM 'xterm -geometry 50x10+40+40 -bg yellow -title L2E-199 -e "echo qube window content; sleep 30"' & sleep 8
  echo "   qubes-guid alive: $(kill -0 $G 2>/dev/null && echo yes || echo NO); windows on :18: $(runuser -u user -- env DISPLAY=:18 timeout 5 xdotool search --name L2E-199 | wc -l)"
  bash $B/shot.sh $S/199-$1.png "Xephyr-L2E-199"
  echo "   qubes-guid log:"; tail -n 5 $B/logs/199-guid-$1.log | sed 's/^/     /'
  echo "   Xephyr log:"; grep -vE "^\s*$|^ls|^crw|^-" $B/logs/199-xephyr-$1.log | tail -n 5 | sed 's/^/     /'
  kill $G 2>/dev/null; pkill -f "Xephyr :18"; sleep 2; wait
}
for build in gdmain gd199; do
  echo; echo "######## build $build"; gset $build
  echo "-- X server without privcmd access"; run_case $build-noprivcmd noprivcmd
done
echo "-- control/regression: PR build, X server with privcmd access"; run_case gd199-privcmd privcmd
echo "-- regression: PR build on the real :0 session (qvm-start-daemon)"
pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 3
qvm-run -q $VM 'xterm -geometry 50x8+120+120 -title L2E-199-regress -e "sleep 20"' & sleep 6
bash $B/shot.sh $S/199-regress-dom0.png L2E-199-regress; wait
restore_stock
pkill -f "qubes-guid -N $VM "; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1
pkill -f "Xephyr :18"; rpm -e xorg-x11-server-Xephyr && echo "Xephyr removed: $(rpm -q xorg-x11-server-Xephyr)"; rm -f /run/l2e-noprivcmd
