#!/bin/bash
# t193wd.sh: qubes-gui-daemon#193 on perf3bm, the withdraw change (rpms/rmwd, tagged "final" in the logs), with the
#   screen kept awake, xfwm4: the withdraw check (m193wd.py, 5 tries each) on main (rmmain), on the PR head
#   (rmre, tree acc76afa, tagged "head") and on this build; then the override-redirect reproducer (m193a2.py:
#   5 minimized, 105 race, 5 reuse, 5 quick tries) and the must-keep list (mk193b.py) on this build; then the
#   withdraw check again on the PR head (tagged "reverted": the tree without the withdraw commit) and on stock.
#   Setup, cleanup and restore are those of t193reb.sh.
set -u
R=/root/e2e/REV193MA2; VM=e2e-r193wd-gui; S=$R/shots-wd; T=/var/tmp/rev193reb
mkdir -p $S $R/logs $T && chmod 0755 $T
exec > >(tee -a $R/logs/t193wd.log) 2>&1
echo "   $(date -u +%FT%TZ) waiting for the dom0 lock and the display lock"
exec 9>/root/e2e/LOCK; flock -w 5400 9 || { echo "LOCK busy"; echo T193WD-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 5400 8 || { echo "LOCK.display busy"; echo T193WD-DONE; exit 3; }
echo "   $(date -u +%FT%TZ) both locks taken"
BOOT=$(cat /proc/sys/kernel/random/boot_id)
sl(){ echo "$(date -u +%FT%TZ) REV-193-MARMAREK-A2 $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
XQ(){ asuser env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfconf-query -c xfce4-notifyd "$@"; }
senv(){ tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-panel | head -1)/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SESSION_MANAGER|HOME|PATH|USER|LOGNAME|LANG)=' | tr '\n' ' '; }
ss(){ (cd / && env -i $(senv) runuser -u user -- timeout 5 xfce4-screensaver-command "$@" < /dev/null 8>&- 9>&- 2>&1 | head -1); }
workarea(){ env $UENV xprop -root _NET_WORKAREA | sed 's/.*= //'; }
WA0=""
fix_workarea(){
  local wa; wa=$(workarea)
  if [ -n "$WA0" ] && [ "$wa" != "$WA0" ]; then
    (cd / && env -i $(senv) runuser -u user -- xfce4-panel -r > /dev/null 2>&1 < /dev/null 8>&- 9>&-); sleep 8
    echo "   work area was $wa; xfce4-panel restarted, now $(workarea)"
    sl "NOTE work area was $wa after a window manager change; xfce4-panel restarted, now $(workarea)"
  fi
}
pkgs(){ echo "   $(rpm -q qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux | tr '\n' ' ')"; echo "   /usr/bin/qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16)"; }
pset(){
  echo "-- install $1"; bash $R/pkg.sh set $R/rpms/$1 2>&1 | grep -E 'Updating|Downgrading|Installing|rror|fail|onflict' | sed 's/^/   /'; pkgs
  rpm -q qubes-gui-daemon | grep -q "\.$1\.fc41" || { echo "   qubes-gui-daemon is not the $1 build: stop"; exit 3; }
}
restore(){
  echo "-- restore stock packages"
  bash $R/pkg.sh set $R/stock '^qubes-(gui|audio)' >/dev/null 2>&1
  bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
  for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do
    echo "   rpm -V $p: $(rpm -V $p >/dev/null 2>&1 && echo clean || rpm -V $p | head -3)"
  done
}
finish(){
  pgrep -u user -x xfwm4 >/dev/null || echo "   WARNING: no xfwm4 running"
  fix_workarea
  if [ -n "${DND_SET:-}" ]; then
    if [ -z "$OLD_DND" ]; then XQ -p /do-not-disturb -r; else XQ -p /do-not-disturb -s "$OLD_DND"; fi
    echo "   desktop notifications: do-not-disturb restored to '$(XQ -p /do-not-disturb 2>/dev/null || echo unset)'"
    sl "NOTE do-not-disturb restored to '$(XQ -p /do-not-disturb 2>/dev/null || echo unset)'"
  fi
  if [ -n "${INHIBIT_SET:-}" ]; then
    pkill -u user -f "xfce4-screensaver-command -i -n rev193a2"; sleep 1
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
  sl "END: qube $VM removed, packages restored, xfwm4 running"
  echo T193WD-DONE
}
if qvm-check -q $VM 2>/dev/null; then echo "qube $VM exists already and is not this run's: stop"; echo T193WD-DONE; exit 3; fi
if bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | grep -q DIFF; then echo "dom0 GUI packages are not the stock set: stop"; bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)'; echo T193WD-DONE; exit 3; fi
trap finish EXIT
WA0=$(workarea); echo "   work area at the start: $WA0"
OLD_DND=$(XQ -p /do-not-disturb 2>/dev/null)
XQ -p /do-not-disturb -n -t bool -s true && DND_SET=1
sl "NOTE do-not-disturb on in xfce4-notifyd for the screenshots (was '${OLD_DND:-unset}'), restored at the end"
echo "   screensaver at the start: $(ss -q)"
ss -d > /dev/null
(cd / && env -i $(senv) runuser -u user -- setsid -f xfce4-screensaver-command -i -n rev193a2 -r screenshots > $T/inhibit.log 2>&1 < /dev/null 8>&- 9>&-) && INHIBIT_SET=1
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
scr=$(python3 $R/scrcheck.py $S/a2-start.png)
echo "   screen at the start: $scr (screensaver: $(ss -q))"
case "$scr" in black=0.9*|black=1.0*) echo "   the screen is black: stop before any package change"; exit 3;; esac
python3 $R/winlist.py | sed 's/^/   window: /'

echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $BOOT $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "   $(rpm -q xfwm4 xorg-x11-server-Xorg python3-xlib xdotool | tr '\n' ' ')"
echo "   stock: $(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} from %{PACKAGER}\n' qubes-gui-daemon)"
bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
pkgs
sl "START: dom0 package swap of the qubes-gui-daemon set (rmmain, rmre, rmwd), throwaway qube $VM, X screensaver and DPMS off for the run; all restored at the end"
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid)
echo "qube $VM: template fedora-44-xfce, no network, domid $D"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm' < $R/bin/t42_guest_icccm
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/orclient && chmod 0755 /tmp/orclient' < $R/bin/orclient
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q xterm zenity xfce4-terminal qubes-gui-agent 2>&1 | tr "\n" " "')"
(cd $R && sha256sum bin/t42_guest_icccm bin/orclient m193a2.py mk193.py t42_dom0_measure.py m193wd.py mk193b.py t193wd.sh pkg.sh scrcheck.py winlist.py | sed 's/^/   /')
for t in rmmain rmre rmwd; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT 2>/dev/null)"; (cd $R/rpms/$t && sha256sum qubes-gui-daemon-4*.rpm | sed 's/^/     /'); done

stubmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'systemctl stop qubes-gui-agent.service; printf "#!/bin/sh\nexit 0\n" > /tmp/stub; chmod +x /tmp/stub; mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; echo "   qube GUI agent stopped, test program takes its place"'; }
agentmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout && umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; echo "   qube GUI agent $(systemctl is-active qubes-gui-agent)"'; asuser /usr/bin/qvm-start-daemon $VM; sleep 3; P=$(pgrep -f "qubes-guid -N $VM " | head -1); echo "   qubes-guid started by qvm-start-daemon, pid $P sha256 $(sha256sum /proc/$P/exe | cut -c1-16)"; }

DELAYS=0,500,1000,2000,3000,5000,10000

echo; echo "######## main ($(cat $R/rpms/rmmain/BUILT 2>/dev/null))"
sl "SWAP rmmain (main)"
pset rmmain
stubmode
M193_TITLE=test-window python3 $R/m193wd.py $VM $D main $S 5 $R/logs/guid-wd-main.log

echo; echo "######## head ($(cat $R/rpms/rmre/BUILT 2>/dev/null))"
sl "SWAP rmre (head)"
pset rmre
stubmode
M193_TITLE=test-window python3 $R/m193wd.py $VM $D head $S 5 $R/logs/guid-wd-head.log

echo; echo "######## final ($(cat $R/rpms/rmwd/BUILT 2>/dev/null))"
sl "SWAP rmwd (final)"
pset rmwd
stubmode
M193_TITLE=test-window python3 $R/m193wd.py $VM $D final $S 5 $R/logs/guid-wd-final.log
echo; echo "######## final, override-redirect reproducer"
stubmode
M193_TITLE=test-window python3 $R/m193a2.py $VM $D final $S 5 15 $DELAYS $R/logs/guid-or-final.log 5 5

echo; echo "######## final, must-keep list"
agentmode
for i in $(seq 1 60); do [ -e /var/run/qubes/guid-running.$D ] && break; sleep 0.5; done
echo "   GUI agent connected: $( [ -e /var/run/qubes/guid-running.$D ] && echo yes || echo no) ($(qvm-run -p --no-gui $VM 'systemctl is-active qubes-gui-agent'))"
sleep 5
python3 $R/mk193b.py $VM final $S
fix_workarea

echo; echo "######## reverted ($(cat $R/rpms/rmre/BUILT 2>/dev/null)): the PR head again, the tree without the withdraw commit"
sl "SWAP rmre (reverted)"
pset rmre
stubmode
python3 $R/m193wd.py $VM $D reverted - 2 $R/logs/guid-wd-reverted.log

echo; echo "######## stock-again (stock packages restored after the run)"
restore
pkgs
stubmode
python3 $R/m193wd.py $VM $D stock-again - 2 $R/logs/guid-wd-stock-again.log
