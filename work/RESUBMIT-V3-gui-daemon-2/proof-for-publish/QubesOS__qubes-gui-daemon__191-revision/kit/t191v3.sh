#!/bin/bash
# qubes-gui-daemon#191 end-to-end run: qubes-guid -p NAME=c:... with dom0 RPMs of main, the PR branch and main again
set -u
D0=/root/e2e/RV3GD2; L=/root/e2e/L2; LANE=RESUBMIT-V3-gui-daemon-2; VM=e2e-rv3gd2-app
UENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority"
asuser(){ runuser -u user -- env $UENV XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
ts(){ date -u +%FT%TZ; }
swaplog(){ echo "$(ts) $LANE $*" >> /root/e2e/SWAP.log; }
gset(){
  echo "-- install $1"
  bash $L/pkg.sh set $D0/rpms/$1 2>&1 | grep -E 'Updating|Downgrading|rror|fail' | sed 's/^/   /'
  rpm -q qubes-gui-daemon qubes-gui-dom0 | sed 's/^/   installed: /'
  echo "   sha256 /usr/bin/qubes-guid $(sha256sum /usr/bin/qubes-guid | cut -c1-16)"
  swaplog "swap: qubes-gui-daemon set -> $1 ($(rpm -q qubes-gui-daemon))"
}
guid_run(){
  pkill -f "qubes-guid -N $VM " ; sleep 1
  ( asuser timeout 20 /usr/bin/qubes-guid -f -N $VM -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.$XID -d $XID -p "$2" > $D0/logs/$1.guid.log 2>&1; echo "exit=$?" >> $D0/logs/$1.guid.log ) &
  sleep 4
  qvm-run -q $VM 'xterm -geometry 60x8+80+80 -title RV3-191 -e "sleep 12"' &
  sleep 6
  W=$(asuser timeout 5 xdotool search --name '^RV3-191$' | head -1)
  if [ -n "$W" ]; then
     N=$(asuser timeout 5 xprop -id $W _RV3_CARD | tr ',' '\n' | wc -l)
     echo "   window $W of $VM is shown; _RV3_CARD has $N values: $(asuser timeout 5 xprop -id $W _RV3_CARD | cut -c1-80)"
  else echo "   no window of $VM on :0"; fi
  wait
  echo "   qubes-guid output:"; grep -v '^$' $D0/logs/$1.guid.log | tail -4 | cut -c1-200 | sed 's/^/     /'
}
exec 9>/root/e2e/LOCK; echo "waiting for /root/e2e/LOCK since $(ts)"; flock 9; echo "lock taken $(ts)"
swaplog "START: qubes-gui-daemon#191 run (dom0 RPMs main, branch, main again; throwaway qube $VM, no netvm); KSM run=$(cat /sys/kernel/mm/ksm/run)"
mkdir -p $D0/logs
echo "== $(ts) qubes-gui-daemon#191, branch commit $(cat $D0/rpms/c191/COMMIT)"
echo "host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}'), KSM run=$(cat /sys/kernel/mm/ksm/run), boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "-- stock before the run:"; bash $L/pkg.sh check stock '^qubes-(gui|audio)' | sed 's/^/   /'
qvm-create -q --class AppVM --template fedora-44-xfce --label red --property netvm= $VM && echo "-- created $VM"
qvm-start -q $VM; XID=$(qvm-prefs $VM xid); echo "qube $VM domid=$XID, agent $(qvm-run -p -u root $VM 'rpm -q qubes-gui-agent')"
VALS=$(seq -s, 1 1000)
for build in main c191 main; do
  echo; echo "######## build $build"; gset $build
  echo "-- case A: 1000 values"; guid_run $build-A "_RV3_CARD=c:$VALS"
  echo "-- case B: 3 values (c:7,8,9)"; guid_run $build-B "_RV3_CARD=c:7,8,9"
  echo "-- case C: empty element (c:1,,2)"; guid_run $build-C "_RV3_CARD=c:1,,2"
  if [ $build = c191 ]; then
    echo "-- normal start by qvm-start-daemon (no -p)"
    pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM; sleep 2
    pgrep -af "qubes-guid -N $VM" | cut -c1-110 | sed 's/^/   /'
    qvm-run -q $VM 'xterm -geometry 60x8+80+80 -title RV3-191-normal -e "sleep 8"' & sleep 6
    W=$(asuser timeout 5 xdotool search --name '^RV3-191-normal$' | head -1)
    [ -n "$W" ] && echo "   window $W of $VM is shown" || echo "   no window of $VM on :0"
    wait
  fi
done
echo; echo "-- restore stock packages"
bash $L/pkg.sh set stock '^qubes-(gui|audio)' >/dev/null 2>&1
bash $L/pkg.sh check stock '^qubes-(gui|audio)' | sed 's/^/   /'
for p in qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 qubes-gui-daemon-selinux qubes-audio-dom0; do echo "   rpm -V $p: $(rpm -V $p >/dev/null 2>&1 && echo clean || rpm -V $p | head -3)"; done
pkill -f "qubes-guid -N $VM "; qvm-shutdown -q --wait $VM; qvm-remove -q -f $VM && echo "-- removed $VM"
swaplog "END: stock qubes-gui-daemon set reinstalled ($(bash $L/pkg.sh check stock '^qubes-(gui|audio)' | grep -c '^OK') of 5 OK, rpm -V $(rpm -V qubes-gui-daemon qubes-gui-dom0 >/dev/null 2>&1 && echo clean || echo DIRTY)), throwaway qube $VM removed; KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "== $(ts) done"
