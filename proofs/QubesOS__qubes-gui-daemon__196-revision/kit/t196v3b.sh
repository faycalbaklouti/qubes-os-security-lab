#!/bin/bash
# qubes-gui-daemon#196 run without a dom0 package change: qubes-guid and Xephyr run from their RPMs unpacked to /var/tmp; which _NET_WORKAREA entry qubes-guid uses, and what it does when the property gets too short (nested Xephyr :17)
set -u
D0=/root/e2e/RV3GD2; T=/var/tmp/rv3gd2; LANE=RESUBMIT-V3-gui-daemon-2; VM=e2e-rv3gd2-wa
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
X17(){ runuser -u user -- env DISPLAY=:17 "$@"; }
ts(){ date -u +%FT%TZ; }
swaplog(){ echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
alive(){ echo "qubes-guid alive: $(kill -0 $G 2>/dev/null && echo yes || echo no), qube windows on :17: $(X17 timeout 5 xdotool search --name '^RV3-196$' 2>/dev/null | wc -l)"; }
exec 8>/root/e2e/LOCK.display; echo "waiting for /root/e2e/LOCK.display since $(ts)"; flock -w 1800 8 || { echo "no display lock"; exit 1; }; echo "display lock taken $(ts)"
swaplog "NOTE START: qubes-gui-daemon#196 run with qubes-guid and Xephyr unpacked from their RPMs to $T (no dom0 package change); throwaway qube $VM, no netvm; KSM run=$(cat /sys/kernel/mm/ksm/run)"
rm -rf $T; mkdir -p $T $D0/logs
for b in main c196; do cp $D0/x-$b/usr/bin/qubes-guid $T/qubes-guid-$b; done; cp $D0/x-xephyr/usr/bin/Xephyr $T/Xephyr; chmod 755 $T $T/*
echo "== $(ts) qubes-gui-daemon#196, branch commit $(cat $D0/rpms/c196/COMMIT)"
echo "host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}'), KSM run=$(cat /sys/kernel/mm/ksm/run), installed $(rpm -q qubes-gui-daemon)"
for b in main c196; do echo "   $T/qubes-guid-$b sha256 $(sha256sum $T/qubes-guid-$b | cut -c1-16) (from qubes-gui-daemon-4.4.0-1.$b.fc41)"; done
echo "   $T/Xephyr from $(basename $D0/../L2/extra/xorg-x11-server-Xephyr-*.rpm)"
qvm-create -q --class AppVM --template fedora-44-xfce --label red --property netvm= $VM && echo "-- created $VM"
qvm-start -q $VM; XID=$(qvm-prefs $VM xid); echo "qube $VM domid=$XID"
for build in main c196 main; do
  echo; echo "######## build $build"
  pkill -f "qubes-guid -N $VM " ; pkill -f "qubes-guid-[a-z0-9]* -f -N $VM "; sleep 1
  asuser env LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so $T/Xephyr :17 -ac -screen 800x560 -no-host-grab -noreset > $D0/logs/196b-xephyr-$build.log 2>&1 &
  sleep 5
  X17 timeout 5 xprop -root -f _NET_NUMBER_OF_DESKTOPS 32c -set _NET_NUMBER_OF_DESKTOPS 3
  X17 timeout 5 xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 0
  X17 timeout 5 xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,800,560,0,20,800,540,0,40,700,500
  echo "-- :17 root:"; X17 timeout 5 xprop -root _NET_CURRENT_DESKTOP _NET_WORKAREA | sed 's/^/   /'
  : > $D0/logs/196b-guid-$build.log; chmod 666 $D0/logs/196b-guid-$build.log
  X17 $T/qubes-guid-$build -f -N $VM -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.$XID -d $XID >> $D0/logs/196b-guid-$build.log 2>&1 &
  G=$!; sleep 4
  qvm-run -q $VM 'xterm -geometry 50x8+40+40 -title RV3-196 -e "sleep 40"' & sleep 6
  echo "-- started: $(alive)"
  echo "-- step 1: _NET_CURRENT_DESKTOP=2 (work area of desktop 2 is 0,40,700,500)"
  X17 timeout 5 xprop -root -f _NET_CURRENT_DESKTOP 32c -set _NET_CURRENT_DESKTOP 2; sleep 3
  echo "   $(alive)"; echo "   qubes-guid: $(grep '^work area' $D0/logs/196b-guid-$build.log | tail -1)"
  echo "-- step 2: _NET_WORKAREA cut to one entry (0,0,800,560) while the current desktop stays 2"
  X17 timeout 5 xprop -root -f _NET_WORKAREA 32c -set _NET_WORKAREA 0,0,800,560; sleep 3
  echo "   $(alive)"
  echo "-- qubes-guid stderr (last lines):"; grep -v '^$' $D0/logs/196b-guid-$build.log | tail -12 | sed 's/^/   /'
  kill $G 2>/dev/null; pkill -f "$T/Xephyr :17"; sleep 1; wait
done
echo; echo "-- clean up"
qvm-shutdown -q --wait $VM; qvm-remove -q -f $VM && echo "-- removed $VM"
rm -rf $T; echo "   $T removed; installed $(rpm -q qubes-gui-daemon), rpm -V qubes-gui-daemon: $(rpm -V qubes-gui-daemon >/dev/null 2>&1 && echo clean || echo DIRTY), Xephyr installed: $(rpm -q xorg-x11-server-Xephyr 2>&1)"
swaplog "NOTE END: qubes-gui-daemon#196 run done; throwaway qube $VM removed, $T removed, no dom0 package change ($(rpm -q qubes-gui-daemon), rpm -V $(rpm -V qubes-gui-daemon >/dev/null 2>&1 && echo clean || echo DIRTY)); KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "== $(ts) done"
