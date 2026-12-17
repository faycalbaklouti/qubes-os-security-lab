#!/bin/bash
# t201r.sh: QubesOS/qubes-gui-daemon#201 rebased onto main cd07eadd, on the real dom0 display of a bare-metal host.
#   Builds main (rbmain), commit 1 alone (rbc1), the branch (rb201) and main again, installed one after the other.
#   For each: a qube maps an override-redirect popup every 100 ms for 50 ms; an unlocked control, then the real
#   xfce4-screensaver lock screen with the blank saver and with the floaters saver, 30 s each, with stacking samples
#   (lockmon.py) and full-screen frames (framecount.py) taken at the same time. On main and on the branch also
#   #193's checks: the withdraw check (m193wd.py), the override-redirect reproducer (m193a2.py) and the must-keep
#   list (mk193b.py). Takes LOCK and LOCK.display; the stock packages come back at the end, rpm -V clean.
set -u
R=/root/kit; VM=test-qube; S=$R/shots; LG=$R/logs; T=/var/tmp/kit
mkdir -p $S $LG $T && chmod 0755 $T
exec > >(tee -a $LG/t201r.log) 2>&1
echo "   $(date -u +%FT%TZ) waiting for the dom0 lock and the display lock"
exec 9>/root/e2e/LOCK; flock -w 7200 9 || { echo "LOCK busy"; echo T201R-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 3600 8 || { echo "LOCK.display busy"; echo T201R-DONE; exit 3; }
echo "   $(date -u +%FT%TZ) both locks taken"
BOOT=$(cat /proc/sys/kernel/random/boot_id)
sl(){ echo "$(date -u +%FT%TZ) this test $* (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log; }
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@" 8>&- 9>&-; }
XQ(){ asuser env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfconf-query "$@"; }
senv(){ tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-panel | head -1)/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SESSION_MANAGER|HOME|PATH|USER|LOGNAME|LANG)=' | tr '\n' ' '; }
ss(){ (cd / && env -i $(senv) runuser -u user -- timeout 5 xfce4-screensaver-command "$@" < /dev/null 8>&- 9>&- 2>&1 | head -1); }
workarea(){ env $UENV xprop -root _NET_WORKAREA | sed 's/.*= //'; }
savers(){ python3 $R/winlist.py | grep -c 'class=Xfce4-screensaver'; }
SID=$(loginctl list-sessions --no-legend | awk '$3=="user" && $4=="seat0"{print $1}' | head -1)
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
# qvm-start-daemon skips every qube when qubesadmin's local name (the host name) isn't the qube's GUI domain "dom0";
# on such a host it runs in a UTS namespace named dom0, with an xauth entry for that name (as in #193's run 7).
start_daemon(){
  rm -f /var/run/qubes/guid-running.$D /var/run/qubes/guid-booting.$D
  if [ "$(hostname)" = dom0 ]; then
    (cd / && runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/qvm-start-daemon $VM > $T/qvm-start-daemon.log 2>&1 < /dev/null 8>&- 9>&-)
  else
    local xa=/run/user/1000/xauth-dom0-kit cookie
    cookie=$(runuser -u user -- xauth -f /run/lightdm/user/xauthority list 2>/dev/null | awk '/unix:0/{print $3; exit}')
    cp /run/lightdm/user/xauthority $xa; chown user $xa; chmod 0600 $xa
    runuser -u user -- xauth -f $xa add dom0/unix:0 MIT-MAGIC-COOKIE-1 "$cookie"
    unshare --uts bash -c "hostname dom0; exec runuser -u user -- env DISPLAY=:0 XAUTHORITY=$xa XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/qvm-start-daemon $VM" > $T/qvm-start-daemon.log 2>&1 < /dev/null 8>&- 9>&-
  fi
  echo "   qvm-start-daemon exit $?: $(tr '\n' ' ' < $T/qvm-start-daemon.log)"
}
stubmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'systemctl stop qubes-gui-agent.service; printf "#!/bin/sh\nexit 0\n" > /tmp/stub; chmod +x /tmp/stub; mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; echo "   qube GUI agent stopped, test program takes its place"' 8>&- 9>&-; }
agentmode(){
  pkill -f "qubes-guid -N $VM "; sleep 1
  qvm-run -p -q --no-gui -u root $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout && umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; echo "   qube GUI agent $(systemctl is-active qubes-gui-agent)"' 8>&- 9>&-
  start_daemon; sleep 3
  for i in $(seq 1 60); do [ -e /var/run/qubes/guid-running.$D ] && break; sleep 0.5; done
  P=$(pgrep -f "qubes-guid -N $VM " | head -1)
  echo "   qubes-guid started by qvm-start-daemon: pid $P, running binary sha256 $(sha256sum /proc/$P/exe | cut -c1-16), GUI agent connected: $( [ -e /var/run/qubes/guid-running.$D ] && echo yes || echo no)"
  echo "   $(tr '\0' ' ' < /proc/$P/cmdline | sed "s/ -[ic] [^ ]*//g" | cut -c1-200)"
}
theme(){
  if [ "$1" = floaters ]; then
    XQ -c xfce4-screensaver -p /saver/mode -n -t int -s 2
    XQ -c xfce4-screensaver -p /saver/themes/list -n -a -t string -s screensavers-xfce-floaters
  else
    if [ -z "$OLD_MODE" ]; then XQ -c xfce4-screensaver -p /saver/mode -r 2>/dev/null; else XQ -c xfce4-screensaver -p /saver/mode -s "$OLD_MODE"; fi
    if [ -z "$OLD_THEMES" ]; then XQ -c xfce4-screensaver -p /saver/themes/list -r 2>/dev/null; else XQ -c xfce4-screensaver -p /saver/themes/list -n -a -t string -s "$OLD_THEMES"; fi
  fi
  echo "   screensaver: mode '$(XQ -c xfce4-screensaver -p /saver/mode 2>/dev/null || echo default)', themes '$(XQ -c xfce4-screensaver -p /saver/themes/list 2>/dev/null | tail -n +3 | tr '\n' ' ' || true)'"
}
lock(){
  touch $T/locked; loginctl lock-session "$SID"
  for i in $(seq 1 40); do
    if [ "$(savers)" -gt 0 ]; then sleep 3; echo "   $(date -u +%T) locked with loginctl lock-session $SID: $(savers) screensaver windows ($(ss -q))"; return 0; fi
    sleep 0.5
  done
  return 1
}
unlock(){
  loginctl unlock-session "$SID"
  for i in $(seq 1 40); do
    if [ "$(savers)" -eq 0 ]; then rm -f $T/locked; echo "   $(date -u +%T) unlocked with loginctl unlock-session $SID ($(ss -q))"; sleep 1; return 0; fi
    sleep 0.5
  done
  return 1
}
popups(){
  if [ "$1" = on ]; then
    ( exec 8>&- 9>&-; qvm-run -q $VM "python3 /tmp/vm-popup.py 100 50" > /dev/null 2>&1 < /dev/null & )
    sleep 6; echo "   popup loop started in the qube (480x160 override-redirect window, mapped every 100 ms for 50 ms)"
  else
    qvm-run -q --no-gui $VM 'pkill -f vm-popup.py' 8>&- 9>&-; sleep 1; echo "   popup loop stopped"
  fi
}
measure(){ # $1 label, $2 seconds, $3 frames to keep
  python3 $R/lockmon.py $2 $VM $1 8>&- 9>&- & local lm=$!
  python3 $R/framecount.py $2 $S $1 $3 8>&- 9>&-
  wait $lm
}
t201_arm(){ # $1 label, $2 rpm set
  echo; echo "######## $1 ($(cat $R/rpms/$2/BUILT))"
  sl "SWAP $2 ($1)"
  pset $2
  agentmode
  echo "   $(qubes-guid --help 2>&1 | grep -- --screensaver-name | sed 's/^ *//')"
  popups on
  echo "-- $1: unlocked (control)"
  measure $1-unlocked 6 4
  for saver in blank floaters; do
    echo "-- $1: locked, $saver saver"
    theme $saver
    lock || { echo "   the screen did not lock: stop"; exit 3; }
    python3 $R/winlist.py | grep 'ovr=1' | sed 's/^/   window (bottom to top): /'
    measure $1-locked-$saver 30 24
    unlock || { echo "   the screen did not unlock: stop"; exit 3; }
  done
  theme blank
  popups off
  cp /var/log/qubes/guid.$VM.log $LG/guid-$1.log 2>/dev/null
}
t193_checks(){ # $1 label
  echo; echo "######## $1: #193 withdraw check"
  stubmode
  M193_TITLE=test-window python3 $R/m193wd.py $VM $D $1 $S 5 $LG/guid-wd-$1.log 8>&- 9>&-
  echo; echo "######## $1: #193 override-redirect reproducer"
  stubmode
  M193_TITLE=test-window python3 $R/m193a2.py $VM $D $1 $S 5 15 0,500,1000,2000,3000,5000,10000 $LG/guid-or-$1.log 5 5 8>&- 9>&-
  echo; echo "######## $1: #193 must-keep list"
  agentmode; sleep 5
  python3 $R/mk193b.py $VM $1 $S 8>&- 9>&-
  fix_workarea
}
finish(){
  [ -e $T/locked ] && { unlock || loginctl unlock-session "$SID"; }
  qvm-run -q --no-gui $VM 'pkill -f vm-popup.py' 8>&- 9>&- 2>/dev/null
  [ -n "${THEME_SET:-}" ] && theme blank
  pgrep -u user -x xfwm4 >/dev/null || echo "   WARNING: no xfwm4 running"
  fix_workarea
  if [ -n "${DND_SET:-}" ]; then
    if [ -z "$OLD_DND" ]; then XQ -c xfce4-notifyd -p /do-not-disturb -r; else XQ -c xfce4-notifyd -p /do-not-disturb -s "$OLD_DND"; fi
    echo "   desktop notifications: do-not-disturb restored to '$(XQ -c xfce4-notifyd -p /do-not-disturb 2>/dev/null || echo unset)'"
  fi
  if [ -n "${INHIBIT_SET:-}" ]; then
    pkill -u user -f "xfce4-screensaver-command -i -n rb201"; sleep 1
    echo "   screensaver inhibit released: $(ss -q)"
  fi
  [ -n "${KEEP:-}" ] && kill $KEEP 2>/dev/null
  if [ -n "${XS_SET:-}" ]; then asuser xset s $XS_OLD; echo "   X screensaver restored: $(asuser xset q | awk '/timeout:/{print "timeout", $2, "cycle", $4}')"; fi
  if [ -n "${DPMS_SET:-}" ]; then asuser xset +dpms; asuser xset dpms $DPMS_OLD; echo "   DPMS restored: $(asuser xset q | awk '/Standby:/{print "standby", $2, "suspend", $4, "off", $6}'), $(asuser xset q | grep -o 'DPMS is [A-Za-z]*')"; fi
  restore
  sl "SWAP END restored stock: $(rpm -q qubes-gui-daemon) sha256=$(sha256sum /usr/bin/qubes-guid | cut -c1-16) rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 qubes-audio-dom0 qubes-gui-daemon-selinux >/dev/null 2>&1 && echo clean || echo DIRTY); screensaver settings, notifications, X screensaver and DPMS restored"
  rm -f /run/user/1000/xauth-dom0-kit
  pkill -f "qubes-guid -N $VM "; qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null; rm -rf $T
  echo "-- throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
  echo "   work area at the end: $(workarea); window manager: $(pgrep -a -u user -x xfwm4); screensaver windows: $(savers)"
  sl "END: throwaway qube $VM removed, packages restored, xfwm4 running"
  echo T201R-DONE
}
if qvm-check -q $VM 2>/dev/null; then echo "qube $VM exists already and is not this run's: stop"; echo T201R-DONE; exit 3; fi
if bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | grep -q DIFF; then echo "dom0 GUI packages are not the stock set: stop"; bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)'; echo T201R-DONE; exit 3; fi
trap finish EXIT
WA0=$(workarea); echo "   work area at the start: $WA0"
OLD_MODE=$(XQ -c xfce4-screensaver -p /saver/mode 2>/dev/null)
OLD_THEMES=$(XQ -c xfce4-screensaver -p /saver/themes/list 2>/dev/null | tail -n +3 | head -1)
THEME_SET=1
echo "   xfce4-screensaver settings at the start: mode '${OLD_MODE:-unset}', themes '${OLD_THEMES:-unset}' (restored at the end)"
OLD_DND=$(XQ -c xfce4-notifyd -p /do-not-disturb 2>/dev/null)
XQ -c xfce4-notifyd -p /do-not-disturb -n -t bool -s true && DND_SET=1
echo "   screensaver at the start: $(ss -q)"
if [ "$(savers)" -gt 0 ]; then loginctl unlock-session "$SID"; sleep 3; echo "   the session was locked: loginctl unlock-session $SID; screensaver windows left: $(savers)"; sl "NOTE the dom0 session was locked by xfce4-screensaver; loginctl unlock-session $SID"; fi
(cd / && env -i $(senv) runuser -u user -- setsid -f xfce4-screensaver-command -i -n kit -r "lock-screen test" > $T/inhibit.log 2>&1 < /dev/null 8>&- 9>&-) && INHIBIT_SET=1
sleep 1; echo "   screensaver now: $(ss -q), idle activation inhibited for the run"
XS_OLD=$(asuser xset q | awk '/timeout:/{print $2, $4}')
DPMS_OLD=$(asuser xset q | awk '/Standby:/{print $2, $4, $6}')
asuser xset dpms force on; asuser xset s reset; asuser xset s off && XS_SET=1; asuser xset -dpms && DPMS_SET=1
( exec 8>&- 9>&-; while sleep 30; do [ -e $T/locked ] || asuser xset s reset; done ) & KEEP=$!
sl "START: dom0 package swap of the qubes-gui-daemon set (rbmain, rbc1, rb201, rbmain), throwaway qube $VM, screen locked and unlocked with loginctl, xfce4-screensaver floaters theme set for some locks, do-not-disturb on, X screensaver and DPMS off; all restored at the end"
echo "   desktop notifications: do-not-disturb on (was '${OLD_DND:-unset}'); waiting 15 s for shown ones to expire"; sleep 15
[ "$(savers)" -gt 0 ] && { echo "   the screen is still locked: stop before any package change"; exit 3; }
scr=$(python3 $R/scrcheck.py $S/start.png)
echo "   screen at the start: $scr"
case "$scr" in black=0.9*|black=1.0*) echo "   the screen is black: stop before any package change"; exit 3;; esac
python3 $R/winlist.py | sed 's/^/   window: /'

echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $BOOT $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "   $(rpm -q xfwm4 xorg-x11-server-Xorg xfce4-screensaver python3-xlib | tr '\n' ' ')"
echo "   xfwm4 compositing: $(XQ -c xfwm4 -p /general/use_compositing); screen $(env $UENV xprop -root _NET_DESKTOP_GEOMETRY | sed 's/.*= //')"
echo "   stock: $(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} from %{PACKAGER}\n' qubes-gui-daemon)"
bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
pkgs
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-start -q $VM 8>&- 9>&- 2>/dev/null; D=$(qvm-prefs $VM xid)
echo "qube $VM: template fedora-44-xfce, no network, domid $D"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm' < $R/bin/t42_guest_icccm 8>&- 9>&-
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/orclient && chmod 0755 /tmp/orclient' < $R/bin/orclient 8>&- 9>&-
qvm-run -p -q --no-gui $VM 'cat > /tmp/vm-popup.py' < $R/vm-popup.py 8>&- 9>&-
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q xterm zenity xfce4-terminal qubes-gui-agent python3-gobject gtk3 2>&1 | tr "\n" " "' 8>&- 9>&-)"
(cd $R && sha256sum bin/t42_guest_icccm bin/orclient vm-popup.py lockmon.py framecount.py m193wd.py m193a2.py mk193b.py t42_dom0_measure.py winlist.py scrcheck.py pkg.sh t201r.sh | sed 's/^/   /')
for t in rbmain rbc1 rb201; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT)"; (cd $R/rpms/$t && sha256sum qubes-gui-daemon-4*.rpm | sed 's/^/     /'); done

t201_arm main rbmain
t193_checks main
t201_arm commit1 rbc1
t201_arm branch rb201
t193_checks branch
t201_arm main-again rbmain
