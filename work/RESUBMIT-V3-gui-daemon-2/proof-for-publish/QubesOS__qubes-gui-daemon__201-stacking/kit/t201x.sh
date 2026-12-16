#!/bin/bash
# t201x.sh: qubes-gui-daemon#201 stacking test in a nested X server with a stand-in locker window: main, main with the name given, the PR branch, main again (root, takes LOCK and LOCK.display)
set -u
source /root/e2e/RCGDW2B/w2b-lib.sh
exec > >(tee -a $LG/t201x.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3600 9 || { echo "LOCK busy"; echo T201X-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 1800 8 || { echo "LOCK.display busy"; echo T201X-DONE; exit 3; }
XEPH=$R/xorg-x11-server-Xephyr-21.1.23-3.fc41.x86_64.rpm
SWAPPED=0
X18(){ runuser -u user -- env DISPLAY=:18 "$@"; }
stop_arm(){ qvm-run -q --no-gui $VM 'pkill -f vm-popup.py' >/dev/null 2>&1; pkill -f "qubes-guid -N $VM "; pkill -f 'standin.py'; pkill -f '^Xephyr :18 '; sleep 2; }
finish(){
  stop_arm
  if [ $SWAPPED = 1 ]; then
    restore
    rpm -q xorg-x11-server-Xephyr >/dev/null 2>&1 && rpm -e xorg-x11-server-Xephyr && echo "   Xephyr removed: $(rpm -q xorg-x11-server-Xephyr)"
    sl "SWAP END restored: $(pkgs)rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux >/dev/null 2>&1 && echo clean || echo DIRTY); Xephyr removed"
  fi
  rm -rf $U
  drop_qube
  sl "END: qube $VM removed"
  echo T201X-DONE
}
trap finish EXIT

env_line
stock_check || exit 4
sl "SWAP START: qubes-gui-daemon set (w2bmain, w2b201, w2bmain), Xephyr for the test, throwaway qube $VM; nested X server only, the dom0 screen locker is not touched"
SWAPPED=1
rpm -Uvh $XEPH 2>&1 | tail -1
user_tools; install -m 0644 $R/standin.py $R/stackmon.py $U/
new_qube
qvm-run -p --no-gui $VM 'cat > /tmp/vm-popup.py' < $R/vm-popup.py
echo "   in the qube: $(qvm-run -p --no-gui $VM 'rpm -q qubes-gui-agent python3-gobject gtk3' | tr '\n' ' ')"
run_arm(){ # $1 label, $2 rpm set, $3 extra qubes-guid arguments
  echo; echo "######## $1"; pset $R/rpms/$2
  echo "   $(qubes-guid --help 2>&1 | grep -- --screensaver-name | sed 's/^ *//')"
  runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so Xephyr :18 -ac -screen 960x700 -title "Xephyr :18 ($1)" -no-host-grab -noreset > $LG/201x-xephyr-$1.log 2>&1 &
  sleep 4
  X18 python3 $U/standin.py 120 > $LG/201x-standin-$1.log 2>&1 &
  sleep 2; LOCKER=$(awk '/stand-in locker window/{print $4}' $LG/201x-standin-$1.log); echo "   $(cat $LG/201x-standin-$1.log)"
  X18 /usr/bin/qubes-guid -f -N $VM -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -d $D $3 > $LG/201x-guid-$1.log 2>&1 &
  sleep 5
  echo "   qubes-guid: $(pgrep -af "qubes-guid -f -N $VM " | head -1 | sed 's/.*qubes-guid/qubes-guid/' | cut -c1-160)"
  ( qvm-run -q $VM "python3 /tmp/vm-popup.py 100 50" >/dev/null 2>&1 & )
  sleep 4
  echo "   $(X18 python3 $U/stackmon.py 20 $LOCKER)"
  X18 python3 $R/xstack.py 2>/dev/null | tail -n 4 | sed 's/^/     /'
  bash $R/shot.sh $LG/shots/201x-$1.png
  stop_arm
}
mkdir -p $LG/shots
run_arm main w2bmain ""
run_arm main-named w2bmain "--screensaver-name xfce4-screensaver"
run_arm branch w2b201 ""
run_arm main-again w2bmain ""
