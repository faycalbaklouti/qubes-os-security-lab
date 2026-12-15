#!/bin/bash
# t193f.sh: qubes-gui-daemon#193 end to end on this dom0, desktop notifications paused, qube named by its role:
#   xfwm4: main, the revision, main again (5 minimized tries, 105 race tries; the must-keep list with screenshots on main and the revision)
#   i3 in place of xfwm4 (it frames without a server grab): main, the revision, main again (105 race tries each)
set -u
R=/root/e2e/run; VM=gui-test; S=$R/shots/193f
mkdir -p $S $R/logs /var/tmp/run && chmod 0755 /var/tmp/run
exec > >(tee -a $R/logs/t193f.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3000 9 || { echo "LOCK busy"; echo T193F-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 2400 8 || { echo "LOCK.display busy"; echo T193F-DONE; exit 3; }
sl(){ echo "$(date -u +%FT%TZ) gui-daemon-revision $*" >> /root/e2e/SWAP.log; }
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
XQ(){ asuser env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfconf-query -c xfce4-notifyd "$@"; }
senv(){ tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-panel | head -1)/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SESSION_MANAGER|HOME|PATH|USER|LOGNAME|LANG)=' | tr '\n' ' '; }
wm(){ # start a window manager in the desktop session without our lock fds
  (cd / && env -i $(senv) runuser -u user -- setsid -f "$@" > /var/tmp/run/wm.log 2>&1 < /dev/null 8>&- 9>&-)
  sleep 4; echo "   window manager now: $(pgrep -a -u user -x i3; pgrep -a -u user -x xfwm4)"
}
workarea(){ env $UENV xprop -root _NET_WORKAREA | sed 's/.*= //'; }
WA0=""
fix_workarea(){ # a new window manager can come up without the panel's strut; leave the shared desktop as it was
  local wa; wa=$(workarea)
  if [ -n "$WA0" ] && [ "$wa" != "$WA0" ]; then
    (cd / && env -i $(senv) runuser -u user -- xfce4-panel -r > /dev/null 2>&1 < /dev/null 8>&- 9>&-); sleep 8
    echo "   work area was $wa; xfce4-panel restarted, now $(workarea)"
    sl "NOTE work area was $wa after a window manager change; xfce4-panel restarted, now $(workarea)"
  fi
}
pkgs(){ echo "   $(rpm -q qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux | tr '\n' ' ')"; echo "   /usr/bin/qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16)"; }
pset(){ echo "-- install $1"; bash /root/e2e/pkg/pkg.sh set $R/rpms/$1 2>&1 | grep -E 'Updating|Downgrading|Installing|rror|fail|onflict' | sed 's/^/   /'; pkgs; }
restore(){
  echo "-- restore stock packages"
  bash /root/e2e/pkg/pkg.sh set /root/e2e/pkg/stock '^qubes-(gui|audio)' >/dev/null 2>&1
  bash /root/e2e/pkg/pkg.sh check /root/e2e/pkg/stock '^qubes-(gui|audio)' | sed 's/^/   /'
  for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do
    echo "   rpm -V $p: $(rpm -V $p >/dev/null 2>&1 && echo clean || rpm -V $p | head -3)"
  done
}
finish(){
  pgrep -u user -x i3 >/dev/null && { echo "-- back to xfwm4"; wm xfwm4 --replace; }
  pgrep -u user -x xfwm4 >/dev/null || echo "   WARNING: no xfwm4 running"
  fix_workarea
  if rpm -q i3 >/dev/null 2>&1; then
    echo "-- remove the temporary i3 packages"; rpm -e i3 libev xcb-util-xrm 2>&1 | sed 's/^/   /'
    sl "NOTE i3 libev xcb-util-xrm removed: $(rpm -q i3 >/dev/null 2>&1 && echo NO || echo yes)"
  fi
  if [ -n "${DND_SET:-}" ]; then
    if [ -z "$OLD_DND" ]; then XQ -p /do-not-disturb -r; else XQ -p /do-not-disturb -s "$OLD_DND"; fi
    echo "   desktop notifications: do-not-disturb restored to '$(XQ -p /do-not-disturb 2>/dev/null || echo unset)'"
    sl "NOTE do-not-disturb restored to '$(XQ -p /do-not-disturb 2>/dev/null || echo unset)'"
  fi
  restore
  sl "SWAP END restored stock: $(rpm -q qubes-gui-daemon) sha256=$(sha256sum /usr/bin/qubes-guid | cut -c1-16) rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 qubes-audio-dom0 >/dev/null 2>&1 && echo clean || echo DIRTY)"
  pkill -f "qubes-guid -N $VM " ; qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null; rm -rf /var/tmp/run
  echo "-- throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
  echo "   work area at the end: $(workarea); window manager: $(pgrep -a -u user -x xfwm4)"
  sl "END: qube $VM removed, packages restored, i3 removed, xfwm4 running"
  echo T193F-DONE
}
if qvm-check -q $VM 2>/dev/null; then echo "qube $VM exists already and is not this run's: stop"; echo T193F-DONE; exit 3; fi
trap finish EXIT
WA0=$(workarea); echo "   work area at the start: $WA0"
OLD_DND=$(XQ -p /do-not-disturb 2>/dev/null)
XQ -p /do-not-disturb -n -t bool -s true && DND_SET=1
sl "NOTE do-not-disturb on in xfce4-notifyd for the screenshots (was '${OLD_DND:-unset}'), restored at the end"
echo "   desktop notifications: do-not-disturb on for the screenshots (was '${OLD_DND:-unset}'); waiting 20 s for shown ones to expire"; sleep 20

echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "   $(rpm -q xfwm4 xorg-x11-server-Xorg python3-xlib | tr '\n' ' ')"
echo "   stock: $(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} from %{PACKAGER}\n' qubes-gui-daemon)"
pkgs
sl "START: dom0 package swap of the qubes-gui-daemon set (rcmain, rc193), temporary install of i3 4.25.1 (--nodeps), libev, xcb-util-xrm for the i3 part, throwaway qube $VM; all removed at the end"
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid)
echo "qube $VM: template fedora-44-xfce, no network, domid $D"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm' < $R/bin/t42_guest_icccm
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/orclient && chmod 0755 /tmp/orclient' < $R/bin/orclient
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q xterm zenity qubes-gui-agent 2>&1 | tr "\n" " "')"
(cd $R && sha256sum bin/t42_guest_icccm bin/orclient m193.py mk193.py t42_dom0_measure.py t193f.sh i3.conf | sed 's/^/   /')
for t in rcmain rc193; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT 2>/dev/null)"; done

stubmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'systemctl stop qubes-gui-agent.service; printf "#!/bin/sh\nexit 0\n" > /tmp/stub; chmod +x /tmp/stub; mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; echo "   qube GUI agent stopped, test program takes its place"'; }
agentmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout && umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; echo "   qube GUI agent $(systemctl is-active qubes-gui-agent)"'; asuser /usr/bin/qvm-start-daemon $VM; sleep 3; P=$(pgrep -f "qubes-guid -N $VM " | head -1); echo "   qubes-guid started by qvm-start-daemon, pid $P sha256 $(sha256sum /proc/$P/exe | cut -c1-16)"; }

DELAYS=0,500,1000,2000,3000,5000,10000
for b in rcmain:main:full rc193:revision:full rcmain:main-again:race; do
  inst=${b%%:*}; rest=${b#*:}; tag=${rest%%:*}; what=${rest#*:}
  echo; echo "######## $tag ($(cat $R/rpms/$inst/BUILT 2>/dev/null))"
  sl "SWAP $inst ($tag)"
  pset $inst
  stubmode
  python3 $R/m193.py $VM $D $tag $S 5 15 $DELAYS $R/logs/guid-f-$tag.log
  if [ "$what" = full ]; then agentmode; python3 $R/mk193.py $VM $tag $S; fi
done

echo; echo "-- i3 in place of xfwm4"
rpm -i $R/i3rpms/libev-4.33-12.fc41.x86_64.rpm $R/i3rpms/xcb-util-xrm-1.3-14.fc41.x86_64.rpm && rpm -i --nodeps $R/i3rpms/i3-4.25.1-1.fc41.x86_64.rpm && echo "   installed: $(rpm -q i3 libev xcb-util-xrm | tr '\n' ' ')"
install -m 0644 $R/i3.conf /var/tmp/run/i3.conf
stubmode
wm i3 -c /var/tmp/run/i3.conf --replace; echo "   $(i3 --version 2>&1 | head -1)"
for b in rcmain:main rc193:revision rcmain:main-again; do
  inst=${b%%:*}; tag=${b#*:}
  echo; echo "######## $tag-i3 ($(cat $R/rpms/$inst/BUILT 2>/dev/null))"
  sl "SWAP $inst ($tag, i3)"
  pset $inst
  python3 $R/m193.py $VM $D $tag-i3 $S 0 15 $DELAYS $R/logs/guid-f-$tag-i3.log
done
echo "-- back to xfwm4"; wm xfwm4 --replace; fix_workarea
