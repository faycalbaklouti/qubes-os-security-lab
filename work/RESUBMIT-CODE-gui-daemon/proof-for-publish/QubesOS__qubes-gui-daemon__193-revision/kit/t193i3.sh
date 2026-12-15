#!/bin/bash
# t193i3.sh: qubes-gui-daemon#193 race with i3 as the window manager (it frames without a server grab): main, map-time check only, the revision
set -u
R=/root/e2e/run; VM=gui-test; S=$R/shots/193i3
mkdir -p $S $R/logs /var/tmp/run && chmod 0755 /var/tmp/run
exec > >(tee -a $R/logs/t193i3.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3000 9 || { echo "LOCK busy"; echo T193I3-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 600 8 || { echo "LOCK.display busy"; echo T193I3-DONE; exit 3; }
sl(){ echo "$(date -u +%FT%TZ) gui-daemon-revision $*" >> /root/e2e/SWAP.log; }
senv(){ tr '\0' '\n' < /proc/$(pgrep -u user -x xfce4-panel | head -1)/environ | grep -E '^(DISPLAY|XAUTHORITY|DBUS_SESSION_BUS_ADDRESS|XDG_RUNTIME_DIR|SESSION_MANAGER|HOME|PATH|USER|LOGNAME|LANG)=' | tr '\n' ' '; }
wm(){ # start a window manager in the desktop session without our lock fds
  (cd / && env -i $(senv) runuser -u user -- setsid -f "$@" > /var/tmp/run/wm.log 2>&1 < /dev/null 8>&- 9>&-)
  sleep 4; echo "   window manager now: $(pgrep -a -u user -x i3; pgrep -a -u user -x xfwm4)"
}
pkgs(){ echo "   $(rpm -q qubes-gui-daemon | tr '\n' ' ') /usr/bin/qubes-guid sha256 $(sha256sum /usr/bin/qubes-guid | cut -c1-16)"; }
pset(){ echo "-- install $1"; bash /root/e2e/pkg/pkg.sh set $R/rpms/$1 2>&1 | grep -E 'rror|fail|onflict' | sed 's/^/   /'; pkgs; }
finish(){
  pgrep -u user -x i3 >/dev/null && { echo "-- back to xfwm4"; wm xfwm4 --replace; }
  pgrep -u user -x xfwm4 >/dev/null || echo "   WARNING: no xfwm4 running"
  echo "-- remove the temporary i3 packages"; rpm -e i3 libev xcb-util-xrm 2>&1 | sed 's/^/   /'; echo "   still installed: $(rpm -q i3 libev xcb-util-xrm 2>&1 | grep -v 'not installed' | tr '\n' ' ')"
  echo "-- restore stock packages"
  bash /root/e2e/pkg/pkg.sh set /root/e2e/pkg/stock '^qubes-(gui|audio)' >/dev/null 2>&1
  bash /root/e2e/pkg/pkg.sh check /root/e2e/pkg/stock '^qubes-(gui|audio)' | sed 's/^/   /'
  for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do echo "   rpm -V $p: $(rpm -V $p >/dev/null 2>&1 && echo clean || rpm -V $p | head -3)"; done
  sl "SWAP END: i3 libev xcb-util-xrm removed ($(rpm -q i3 >/dev/null 2>&1 && echo NOT || echo yes)), stock $(rpm -q qubes-gui-daemon) rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 qubes-audio-dom0 >/dev/null 2>&1 && echo clean || echo DIRTY), xfwm4 running: $(pgrep -u user -x xfwm4 >/dev/null && echo yes || echo NO)"
  pkill -f "qubes-guid -N $VM "; qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null; rm -rf /var/tmp/run
  echo "-- throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
  sl "END: qube $VM removed"
  echo T193I3-DONE
}
trap finish EXIT
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) KSM run=$(cat /sys/kernel/mm/ksm/run)"
sl "START: temporary install of i3 4.25.1 (--nodeps: the perl helper scripts are not used), libev, xcb-util-xrm for a window-manager test; dom0 package swap rcmain/rc193m/rc193; throwaway qube $VM; removed at the end"
rpm -i $R/i3rpms/libev-4.33-12.fc41.x86_64.rpm $R/i3rpms/xcb-util-xrm-1.3-14.fc41.x86_64.rpm && rpm -i --nodeps $R/i3rpms/i3-4.25.1-1.fc41.x86_64.rpm && echo "   installed: $(rpm -q i3 libev xcb-util-xrm | tr '\n' ' ')"
install -m 0644 $R/i3.conf /var/tmp/run/i3.conf
qvm-check -q $VM 2>/dev/null || qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid); echo "qube $VM domid $D"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm' < $R/bin/t42_guest_icccm
qvm-run -p -q --no-gui -u root $VM 'systemctl stop qubes-gui-agent.service; printf "#!/bin/sh\nexit 0\n" > /tmp/stub; chmod +x /tmp/stub; mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; echo "   qube GUI agent stopped, test program takes its place"'
echo "-- i3 replaces xfwm4"; wm i3 -c /var/tmp/run/i3.conf --replace; echo "   $(i3 --version 2>&1 | head -1)"
for b in rcmain rc193m rc193; do
  echo; echo "######## $b with i3 ($(cat $R/rpms/$b/BUILT))"
  sl "SWAP $b (i3 test)"; pset $b
  python3 $R/m193.py $VM $D $b-i3 $S 0 15 0,500,1000,2000,3000,5000,10000 $R/logs/guid-$b-i3.log
done
