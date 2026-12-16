#!/bin/bash
# t193re.sh: qubes-gui-daemon#193, live run of the rewritten commit (rpms/rmre, tagged "final" in the logs):
#   xfwm4: main (one minimized try for the screenshots, 5 quick tries); this build (5 minimized tries, the first
#   with screenshots, 105 race tries, 5 reuse and 5 quick tries); the must-keep list with the qube's own agent on
#   this build; main again (5 minimized, 30 race, 5 quick tries);
#   i3 in place of xfwm4: this build, 105 race tries; stock restored at the end.
#   Setup, cleanup and restore are those of t193a2c.sh (run 3).
set -u
R=/root/e2e/REV193MA2; VM=${VM:-test-qube}; S=$R/shots-re; T=/var/tmp/rev193re
mkdir -p $S $R/logs $T && chmod 0755 $T
exec > >(tee -a $R/logs/t193re.log) 2>&1
echo "   $(date -u +%FT%TZ) waiting for the dom0 lock and the display lock"
exec 9>/root/e2e/LOCK; flock -w 1800 9 || { echo "LOCK busy"; echo T193RE-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 1800 8 || { echo "LOCK.display busy"; echo T193RE-DONE; exit 3; }
echo "   $(date -u +%FT%TZ) both locks taken"
BOOT=$(cat /proc/sys/kernel/random/boot_id)
sl(){ echo "$(date -u +%FT%TZ) REV-193-MARMAREK-A2 $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
XQ(){ asuser env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus xfconf-query -c xfce4-notifyd "$@"; }
senv(){ tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-panel | head -1)/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SESSION_MANAGER|HOME|PATH|USER|LOGNAME|LANG)=' | tr '\n' ' '; }
wm(){
  (cd / && env -i $(senv) runuser -u user -- setsid -f "$@" > $T/wm.log 2>&1 < /dev/null 8>&- 9>&-)
  sleep 4; echo "   window manager now: $(pgrep -a -u user -x i3; pgrep -a -u user -x xfwm4)"
}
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
guidpid(){ pgrep -f "^/usr/bin/qubes-guid .*-d $D( |$)" | head -1; }
XA=$T/xauth.any
startguid(){
  local p; p=$(guidpid); [ -n "$p" ] && kill $p; sleep 1
  [ -n "$(guidpid)" ] && { kill -9 $(guidpid); sleep 1; }
  rm -f /var/run/qubes/guid-running.$D
  rm -f $XA; xauth -f /run/lightdm/user/xauthority nlist :0 | sed -e 's/^..../ffff/' | xauth -f $XA nmerge - ; chown user $XA; chmod 0600 $XA
  (cd / && timeout 60 unshare --uts sh -c "hostname dom0; exec runuser -u user -- env DISPLAY=:0 XAUTHORITY=$XA XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus /usr/bin/qvm-start-daemon $VM" < /dev/null > $T/qsd.log 2>&1 8>&- 9>&-)
  echo "   qvm-start-daemon exit $?: $(tr '\n' ' ' < $T/qsd.log)"
  for i in $(seq 1 20); do p=$(guidpid); [ -n "$p" ] && break; sleep 0.5; done
  echo "   qubes-guid started by qvm-start-daemon: pid ${p:-none} exe sha256 $( [ -n "$p" ] && sha256sum /proc/$p/exe | cut -c1-16) args: $( [ -n "$p" ] && tr '\0' ' ' < /proc/$p/cmdline)"
  [ -n "$p" ] || { echo "   no qubes-guid for $VM: stop"; tail -5 /var/log/qubes/guid.$VM.log 2>/dev/null | sed 's/^/   guid log: /'; exit 3; }
  sleep 2
}
OTHER=""
finish(){
  pgrep -u user -x i3 >/dev/null && { echo "-- back to xfwm4"; wm xfwm4 --replace; }
  pgrep -u user -x xfwm4 >/dev/null || echo "   WARNING: no xfwm4 running"
  fix_workarea
  if rpm -q i3 >/dev/null 2>&1; then
    echo "-- remove the temporary i3 packages"; rpm -e i3 libev xcb-util-xrm 2>&1 | sed 's/^/   /'
    sl "NOTE i3 libev xcb-util-xrm removed: $(rpm -q i3 >/dev/null 2>&1 && echo NO || echo yes)"
  fi
  for w in $OTHER; do
    asuser timeout 5 xdotool windowactivate "$w" >/dev/null 2>&1
    echo "   window $w of another qube restored: $(python3 $R/winlist.py | grep -c "^$(printf '0x%08x' $w)")"
    sl "NOTE window $w of another test qube restored after the screenshots"
  done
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
  [ -n "${D:-}" ] && { p=$(guidpid); [ -n "$p" ] && kill $p; pkill -f "pacat-simple-vchan -l $D " ; }
  qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null; rm -rf $T
  echo "-- throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
  echo "   work area at the end: $(workarea); window manager: $(pgrep -a -u user -x xfwm4)"
  sl "END: qube $VM removed, packages restored, i3 removed, xfwm4 running"
  echo T193RE-DONE
}
if qvm-check -q $VM 2>/dev/null; then echo "qube $VM exists already and is not this run's: stop"; echo T193RE-DONE; exit 3; fi
if bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | grep -q DIFF; then echo "dom0 GUI packages are not the stock set: stop"; bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)'; echo T193RE-DONE; exit 3; fi
if rpm -q i3 >/dev/null 2>&1; then echo "i3 is installed already and is not this run's: stop"; echo T193RE-DONE; exit 3; fi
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
for o in $(python3 $R/winlist.py | awk '$5!="vm=None" && $5!="vm='$VM'" {print $1}'); do
  OTHER="$OTHER $((o))"; asuser timeout 5 xdotool windowminimize "$((o))"; sleep 1
  echo "   window $o of another test qube minimized for the screenshots (restored at the end)"
  sl "NOTE window $o of another test qube minimized for the screenshots, restored at the end"
done
scr=$(python3 $R/scrcheck.py $S/c-start.png)
echo "   screen at the start: $scr (screensaver: $(ss -q))"
case "$scr" in black=0.9*|black=1.0*) echo "   the screen is black: stop before any package change"; exit 3;; esac
python3 $R/winlist.py | sed 's/^/   window: /'

echo "== $(date -u +%FT%TZ) boot_id $BOOT $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "   $(rpm -q xfwm4 xorg-x11-server-Xorg python3-xlib xdotool python3-qubesadmin | tr '\n' ' ')"
bash $R/pkg.sh check $R/stock '^qubes-(gui|audio)' | sed 's/^/   /'
pkgs
sl "START: dom0 package swap of the qubes-gui-daemon set (rmmain, rmre), temporary install of i3 4.25.1 (--nodeps), libev, xcb-util-xrm for the i3 part, throwaway qube $VM, X screensaver and DPMS off for the run; all restored at the end"
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-prefs -s $VM qrexec_timeout 600
qvm-start -q $VM || { echo "   qvm-start $VM failed: stop"; exit 3; }
D=$(qvm-prefs $VM xid)
echo "qube $VM: template fedora-44-xfce, no network, domid $D"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm' < $R/bin/t42_guest_icccm
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/orclient && chmod 0755 /tmp/orclient' < $R/bin/orclient
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q xterm zenity xfce4-terminal qubes-gui-agent 2>&1 | tr "\n" " "')"
(cd $R && sha256sum bin/t42_guest_icccm bin/orclient m193a2.py mk193.py t42_dom0_measure.py t193re.sh mk193b.py pkg.sh scrcheck.py winlist.py i3.conf | sed 's/^/   /')
for t in rmmain rmre; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT 2>/dev/null)"; (cd $R/rpms/$t && sha256sum qubes-gui-daemon-4*.rpm | sed 's/^/     /'); done

stubmode(){ p=$(guidpid); [ -n "$p" ] && kill $p; sleep 1; qvm-run -p -q --no-gui -u root $VM 'systemctl stop qubes-gui-agent.service; printf "#!/bin/sh\nexit 0\n" > /tmp/stub; chmod +x /tmp/stub; mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; echo "   qube GUI agent stopped, test program takes its place"'; }
agentmode(){ p=$(guidpid); [ -n "$p" ] && kill $p; sleep 1; qvm-run -p -q --no-gui -u root $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout && umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; echo "   qube GUI agent $(systemctl is-active qubes-gui-agent)"'; startguid; }

DELAYS=0,500,1000,2000,3000,5000,10000

echo; echo "######## main ($(cat $R/rpms/rmmain/BUILT 2>/dev/null))"
sl "SWAP rmmain (main)"
pset rmmain
stubmode
M193_TITLE=test-window python3 $R/m193a2.py $VM $D main $S 1 0 0 $R/logs/guid-re-main.log 0 5

echo; echo "######## final ($(cat $R/rpms/rmre/BUILT 2>/dev/null))"
sl "SWAP rmre (final)"
pset rmre
stubmode
M193_TITLE=test-window python3 $R/m193a2.py $VM $D final $S 5 15 $DELAYS $R/logs/guid-re-final.log 5 5

echo; echo "######## final ($(cat $R/rpms/rmre/BUILT 2>/dev/null)), must-keep list"
agentmode
for i in $(seq 1 60); do [ -e /var/run/qubes/guid-running.$D ] && break; sleep 0.5; done
echo "   GUI agent connected: $( [ -e /var/run/qubes/guid-running.$D ] && echo yes || echo no) ($(qvm-run -p --no-gui $VM 'systemctl is-active qubes-gui-agent'))"
sleep 5
python3 $R/mk193b.py $VM final $S
fix_workarea

echo; echo "######## main-again ($(cat $R/rpms/rmmain/BUILT 2>/dev/null)), after the revision"
sl "SWAP rmmain (main-again)"
pset rmmain
stubmode
python3 $R/m193a2.py $VM $D main-again - 5 15 1000,3000 $R/logs/guid-re-main-again.log 0 5

echo; echo "-- i3 in place of xfwm4"
rpm -i $R/i3rpms/libev-4.33-12.fc41.x86_64.rpm $R/i3rpms/xcb-util-xrm-1.3-14.fc41.x86_64.rpm && rpm -i --nodeps $R/i3rpms/i3-4.25.1-1.fc41.x86_64.rpm && echo "   installed: $(rpm -q i3 libev xcb-util-xrm | tr '\n' ' ')"
install -m 0644 $R/i3.conf $T/i3.conf
wm i3 -c $T/i3.conf --replace; echo "   $(i3 --version 2>&1 | head -1)"
echo; echo "######## final-i3 ($(cat $R/rpms/rmre/BUILT 2>/dev/null))"
sl "SWAP rmre (final, i3)"
pset rmre
python3 $R/m193a2.py $VM $D final-i3 - 0 15 $DELAYS $R/logs/guid-re-final-i3.log 0 0
echo "-- back to xfwm4"; wm xfwm4 --replace; fix_workarea
