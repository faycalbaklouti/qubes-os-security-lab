#!/bin/bash
# t193e.sh: qubes-gui-daemon#193 revision end to end on this dom0: main, map-time check only, the revision, main again
set -u
R=/root/e2e/run; VM=gui-test; S=$R/shots/193
mkdir -p $S $R/logs
exec > >(tee -a $R/logs/t193e.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3000 9 || { echo "LOCK busy"; echo T193E-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 600 8 || { echo "LOCK.display busy"; echo T193E-DONE; exit 3; }
sl(){ echo "$(date -u +%FT%TZ) gui-daemon-revision $*" >> /root/e2e/SWAP.log; }
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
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
  restore
  sl "SWAP END restored stock: $(rpm -q qubes-gui-daemon) sha256=$(sha256sum /usr/bin/qubes-guid | cut -c1-16) rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 qubes-audio-dom0 >/dev/null 2>&1 && echo clean || echo DIRTY)"
  pkill -f "qubes-guid -N $VM " ; qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null
  echo "-- throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
  sl "END: qube $VM removed, packages restored"
  echo T193E-DONE
}
trap finish EXIT

echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "   $(rpm -q xfwm4 xorg-x11-server-Xorg python3-xlib | tr '\n' ' ')"
echo "   stock: $(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE} from %{PACKAGER}\n' qubes-gui-daemon)"
pkgs
sl "START: dom0 package swap of the qubes-gui-daemon set (rcmain, rc193m, rc193), throwaway qube $VM"
qvm-check -q $VM 2>/dev/null || qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid)
echo "qube $VM: template fedora-44-xfce, no network, domid $D"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/t42_guest_icccm && chmod 0755 /tmp/t42_guest_icccm' < $R/bin/t42_guest_icccm
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/orclient && chmod 0755 /tmp/orclient' < $R/bin/orclient
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q xterm zenity qubes-gui-agent 2>&1 | tr "\n" " "')"
(cd $R && sha256sum bin/* *.py *.sh | sed 's/^/   /')
for t in rcmain rc193m rc193; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT 2>/dev/null)"; done

stubmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'systemctl stop qubes-gui-agent.service; printf "#!/bin/sh\nexit 0\n" > /tmp/stub; chmod +x /tmp/stub; mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout || mount --bind /tmp/stub /etc/qubes-rpc/qubes.SetMonitorLayout; echo "   qube GUI agent stopped, test program takes its place"'; }
agentmode(){ pkill -f "qubes-guid -N $VM "; sleep 1; qvm-run -p -q --no-gui -u root $VM 'mountpoint -q /etc/qubes-rpc/qubes.SetMonitorLayout && umount /etc/qubes-rpc/qubes.SetMonitorLayout; systemctl start qubes-gui-agent.service; echo "   qube GUI agent $(systemctl is-active qubes-gui-agent)"'; asuser /usr/bin/qvm-start-daemon $VM; sleep 3; P=$(pgrep -f "qubes-guid -N $VM " | head -1); echo "   qubes-guid started by qvm-start-daemon, pid $P sha256 $(sha256sum /proc/$P/exe | cut -c1-16)"; }

DELAYS=0,500,1000,2000,3000,5000,10000
for b in rcmain:rcmain:full rc193m:rc193m:race rc193:rc193:full rcmain:rcmain-again:race; do
  inst=${b%%:*}; rest=${b#*:}; tag=${rest%%:*}; what=${rest#*:}
  echo; echo "######## $tag ($(cat $R/rpms/$inst/BUILT 2>/dev/null))"
  sl "SWAP $inst ($tag)"
  pset $inst
  stubmode
  python3 $R/m193.py $VM $D $tag $S 5 15 $DELAYS $R/logs/guid-$tag.log
  if [ "$what" = full ]; then agentmode; python3 $R/mk193.py $VM $tag $S; fi
done
