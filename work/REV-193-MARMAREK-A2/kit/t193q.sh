#!/bin/bash
# t193q.sh: fourth run of qubes-gui-daemon#193, with the screen kept awake for the whole run (run 3's screen locked after 5 minutes):
#   xfwm4: main and the tree that ships (rmfinal), one minimized try each for the screenshots, then the must-keep list on rmfinal
set -u
R=/root/e2e/REV193M; VM=gui-test; S=$R/shots; T=/var/tmp/rev193q
mkdir -p $S $R/logs $T && chmod 0755 $T
exec > >(tee -a $R/logs/t193q.log) 2>&1
echo "   $(date -u +%FT%TZ) waiting for the dom0 lock and the display lock"
exec 9>/root/e2e/LOCK; flock -w 7200 9 || { echo "LOCK busy"; echo T193Q-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 3600 8 || { echo "LOCK.display busy"; echo T193Q-DONE; exit 3; }
echo "   $(date -u +%FT%TZ) both locks taken"
sl(){ echo "$(date -u +%FT%TZ) REV-193-MARMAREK $*" >> /root/e2e/SWAP.log; }
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
XQ(){ asuser env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfconf-query -c xfce4-notifyd "$@"; }
senv(){ tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-panel | head -1)/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SESSION_MANAGER|HOME|PATH|USER|LOGNAME|LANG)=' | tr '\n' ' '; }
wm(){ # start a window manager in the desktop session without our lock fds
  (cd / && env -i $(senv) runuser -u user -- setsid -f "$@" > $T/wm.log 2>&1 < /dev/null 8>&- 9>&-)
  sleep 4; echo "   window manager now: $(pgrep -a -u user -x i3; pgrep -a -u user -x xfwm4)"
}
ss(){ (cd / && env -i $(senv) runuser -u user -- timeout 5 xfce4-screensaver-command "$@" < /dev/null 8>&- 9>&- 2>&1 | head -1); }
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
pset(){ echo "-- install $1"; bash /root/e2e/L2/pkg.sh set $R/rpms/$1 2>&1 | grep -E 'Updating|Downgrading|Installing|rror|fail|onflict' | sed 's/^/   /'; pkgs; }
restore(){
  echo "-- restore stock packages"
  bash /root/e2e/L2/pkg.sh set /root/e2e/L2/stock '^qubes-(gui|audio)' >/dev/null 2>&1
  bash /root/e2e/L2/pkg.sh check /root/e2e/L2/stock '^qubes-(gui|audio)' | sed 's/^/   /'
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
  if [ -n "${INHIBIT_SET:-}" ]; then
    pkill -u user -f "xfce4-screensaver-command -i -n rev193m"; sleep 1
    echo "   screensaver inhibit released: $(ss -q)"
    sl "NOTE screensaver inhibit released ($(ss -q))"
  fi
  [ -n "${KEEP:-}" ] && kill $KEEP 2>/dev/null
  if [ -n "${XS_SET:-}" ]; then
    asuser xset s $XS_OLD
    echo "   X screensaver restored: $(asuser xset q | awk '/timeout:/{print "timeout", $2, "cycle", $4}')"
    sl "NOTE X screensaver restored (s $XS_OLD)"
  fi
  if [ -n "${DPMS_SET:-}" ]; then
    asuser xset +dpms; asuser xset dpms $DPMS_OLD
    echo "   DPMS restored: $(asuser xset q | awk '/Standby:/{print "standby", $2, "suspend", $4, "off", $6}'), $(asuser xset q | grep -o 'DPMS is [A-Za-z]*')"
    sl "NOTE DPMS restored (dpms $DPMS_OLD, enabled)"
  fi
  restore
  sl "SWAP END restored stock: $(rpm -q qubes-gui-daemon) sha256=$(sha256sum /usr/bin/qubes-guid | cut -c1-16) rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 qubes-audio-dom0 qubes-gui-daemon-selinux >/dev/null 2>&1 && echo clean || echo DIRTY)"
  pkill -f "qubes-guid -N $VM " ; qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null; rm -rf $T
  echo "-- throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
  echo "   work area at the end: $(workarea); window manager: $(pgrep -a -u user -x xfwm4)"
  sl "END: qube $VM removed, packages restored, i3 removed, xfwm4 running"
  echo T193Q-DONE
}
if qvm-check -q $VM 2>/dev/null; then echo "qube $VM exists already and is not this run's: stop"; echo T193Q-DONE; exit 3; fi
if bash /root/e2e/L2/pkg.sh check /root/e2e/L2/stock '^qubes-(gui|audio)' | grep -q DIFF; then echo "dom0 GUI packages are not the stock set: stop"; bash /root/e2e/L2/pkg.sh check /root/e2e/L2/stock '^qubes-(gui|audio)'; echo T193Q-DONE; exit 3; fi
trap finish EXIT
WA0=$(workarea); echo "   work area at the start: $WA0"
OLD_DND=$(XQ -p /do-not-disturb 2>/dev/null)
XQ -p /do-not-disturb -n -t bool -s true && DND_SET=1
sl "NOTE do-not-disturb on in xfce4-notifyd for the screenshots (was '${OLD_DND:-unset}'), restored at the end"
echo "   screensaver at the start: $(ss -q)"
ss -d > /dev/null
(cd / && env -i $(senv) runuser -u user -- setsid -f xfce4-screensaver-command -i -n rev193m -r screenshots > $T/inhibit.log 2>&1 < /dev/null 8>&- 9>&-) && INHIBIT_SET=1
sleep 1; echo "   screensaver now: $(ss -q), inhibited for the run"
sl "NOTE xfce4-screensaver inhibited for the run (released at the end)"
echo "   desktop notifications: do-not-disturb on for the screenshots (was '${OLD_DND:-unset}'); waiting 20 s for shown ones to expire"; sleep 20
XS_OLD=$(asuser xset q | awk '/timeout:/{print $2, $4}')
DPMS_OLD=$(asuser xset q | awk '/Standby:/{print $2, $4, $6}')
asuser xset dpms force on; asuser xset s reset; asuser xset s off && XS_SET=1; asuser xset -dpms && DPMS_SET=1
sl "NOTE X screensaver and DPMS off for the run (were: s $XS_OLD, dpms $DPMS_OLD), restored at the end"
( exec 8>&- 9>&-; while sleep 30; do asuser xset s reset; done ) & KEEP=$!
sleep 2; ss -d > /dev/null; sleep 2
SID=$(loginctl list-sessions --no-legend | awk '$3=="user" && $4=="seat0"{print $1}' | head -1)
if python3 $R/winlist.py | grep -q 'class=Xfce4-screensaver'; then
  loginctl unlock-session "$SID"; sleep 3; ss -d > /dev/null; sleep 2
  n=$(python3 $R/winlist.py | grep -c 'class=Xfce4-screensaver')
  echo "   the dom0 session was locked by xfce4-screensaver: loginctl unlock-session $SID; screensaver windows left: $n"
  sl "NOTE the dom0 session was locked by xfce4-screensaver; loginctl unlock-session $SID for the screenshots (screensaver windows left: $n; it locks again after the idle time once the run restores the settings)"
fi
if python3 $R/winlist.py | grep -q 'class=Xfce4-screensaver'; then echo "   the screen is still locked: stop before any package change"; exit 3; fi
p=$(python3 $R/winlist.py | awk '/class=Qrexec-policy-agent name=Operation execution/{print $1}' | head -1)
if [ -n "$p" ] && ! qvm-check -q untrusted-test 2>/dev/null && ! qvm-check -q vault-test 2>/dev/null; then
  c=$(asuser timeout 5 xdotool search --name 'Operation execution' | head -1)
  [ -n "$c" ] && asuser timeout 5 xdotool windowminimize "$c"; sleep 1
  echo "   leftover prompt of another test (untrusted-test to vault-test, both removed): minimized, still in the taskbar"
  sl "NOTE leftover qrexec prompt of EXP-U50-01-FABLE (window $c): minimized with xdotool windowminimize, not answered; it stays in the taskbar"
fi
dw=$(python3 $R/winlist.py | awk '/class=Xfdesktop/{print $1" "$3}' | head -1)
if [ -n "$dw" ] && [ "${dw#* }" != "+0+0" ]; then
  asuser timeout 5 xdotool windowmove "${dw%% *}" 0 0; sleep 1
  echo "   desktop window was at ${dw#* }, moved to +0+0: $(python3 $R/winlist.py | awk '/class=Xfdesktop/{print $3}')"
  sl "NOTE the xfdesktop window was at ${dw#* }; moved back to +0+0"
fi
scr=$(python3 $R/scrcheck.py $S/q-start.png)
echo "   screen at the start: $scr (screensaver: $(ss -q))"
case "$scr" in black=0.9*|black=1.0*) echo "   the screen is black: stop before any package change"; exit 3;; esac
python3 $R/winlist.py | sed 's/^/   window: /'

echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "   $(rpm -q xfwm4 xorg-x11-server-Xorg python3-xlib xdotool | tr '\n' ' ')"
echo "   stock: $(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} from %{PACKAGER}\n' qubes-gui-daemon)"
bash /root/e2e/L2/pkg.sh check /root/e2e/L2/stock '^qubes-(gui|audio)' | sed 's/^/   /'
pkgs
sl "START: dom0 package swap of the qubes-gui-daemon set (rmmain, rmfinal), throwaway qube $VM, X screensaver and DPMS off for the run; all restored at the end"
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid)
echo "qube $VM: template fedora-44-xfce, no network, domid $D"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm' < $R/bin/t42_guest_icccm
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/orclient && chmod 0755 /tmp/orclient' < $R/bin/orclient
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q xterm zenity xfce4-terminal qubes-gui-agent 2>&1 | tr "\n" " "')"
(cd $R && sha256sum bin/t42_guest_icccm bin/orclient m193.py mk193.py t42_dom0_measure.py t193q.sh scrcheck.py winlist.py | sed 's/^/   /')
for t in rmmain rmfinal; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT 2>/dev/null)"; (cd $R/rpms/$t && sha256sum qubes-gui-daemon-4*.rpm | sed 's/^/     /'); done

stubmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'systemctl stop qubes-gui-agent.service; printf "#!/bin/sh\nexit 0\n" > /tmp/stub; chmod +x /tmp/stub; mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; echo "   qube GUI agent stopped, test program takes its place"'; }
agentmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout && umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; echo "   qube GUI agent $(systemctl is-active qubes-gui-agent)"'; asuser /usr/bin/qvm-start-daemon $VM; sleep 3; P=$(pgrep -f "qubes-guid -N $VM " | head -1); echo "   qubes-guid started by qvm-start-daemon, pid $P sha256 $(sha256sum /proc/$P/exe | cut -c1-16)"; }

DELAYS=0,500,1000,2000,3000,5000,10000
for b in rmmain:main:shots rmfinal:final:full; do
  inst=${b%%:*}; rest=${b#*:}; tag=${rest%%:*}; what=${rest#*:}
  if [ "$inst" = stock ]; then
    echo; echo "######## $tag (installed $(rpm -q qubes-gui-daemon))"
    pkgs
  else
    echo; echo "######## $tag ($(cat $R/rpms/$inst/BUILT 2>/dev/null))"
    sl "SWAP $inst ($tag)"
    pset $inst
  fi
  stubmode
  python3 $R/m193.py $VM $D $tag $S 1 0 0 $R/logs/guid-$tag-run4.log 0
  if [ "$what" = full ]; then agentmode; python3 $R/mk193.py $VM $tag $S; fix_workarea; fi
done

