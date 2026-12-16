#!/bin/bash
# t199w.sh: qubes-gui-daemon#199 revision on this dom0; main, the revision, main again (root, takes LOCK and LOCK.display)
set -u
source /root/e2e/RCGDW2B/w2b-lib.sh
exec > >(tee -a $LG/t199w.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3600 9 || { echo "LOCK busy"; echo T199W-DONE; exit 3; }
exec 8>/root/e2e/LOCK.display; flock -w 1800 8 || { echo "LOCK.display busy"; echo T199W-DONE; exit 3; }
XEPH=$R/xorg-x11-server-Xephyr-21.1.23-3.fc41.x86_64.rpm
SWAPPED=0
finish(){
  pkill -f '^Xephyr :1[89] '; pkill -f "qubes-guid -N $VM "; sleep 1
  if [ $SWAPPED = 1 ]; then
    restore
    rpm -q xorg-x11-server-Xephyr >/dev/null 2>&1 && rpm -e xorg-x11-server-Xephyr && echo "   Xephyr removed: $(rpm -q xorg-x11-server-Xephyr)"
    sl "SWAP END restored: $(pkgs)rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux >/dev/null 2>&1 && echo clean || echo DIRTY); Xephyr removed"
  fi
  rm -f /run/w2b-noprivcmd /run/w2b-nognt; rm -rf $U
  drop_qube
  sl "END: qube $VM removed"
  echo T199W-DONE
}
trap finish EXIT

env_line
stock_check || exit 4
sl "SWAP START: qubes-gui-daemon set (w2bmain, w2b199, w2bmain), Xephyr for the test, throwaway qube $VM"
SWAPPED=1
rpm -Uvh $XEPH 2>&1 | tail -1; rpm -q xorg-x11-server-Xephyr
user_tools
new_qube
asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 3
echo "   qvm-start-daemon wrote $(ls /var/run/qubes/guid-conf.$D 2>&1)"
touch /run/w2b-noprivcmd /run/w2b-nognt; chmod 000 /run/w2b-noprivcmd /run/w2b-nognt

xeph(){ # $1 tag, $2 noprivcmd|privcmd|nognt, $3 display
  local pre=""
  case $2 in noprivcmd) pre="mount --bind /run/w2b-noprivcmd /dev/xen/privcmd;";; nognt) pre="mount --bind /run/w2b-nognt /dev/xen/gntdev;";; esac
  unshare -m --propagation private bash -c "$pre runuser -u user -- sh -c '(head -c0 < /dev/xen/privcmd) 2>/dev/null && echo privcmd-open-ok || echo privcmd-open-denied; (head -c0 < /dev/xen/gntdev) 2>/dev/null && echo gntdev-open-ok || echo gntdev-open-denied; exec env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so Xephyr $3 -ac -screen 800x560 -title \"Xephyr $3 ($1)\" -no-host-grab -noreset'" > $LG/xephyr-$1.log 2>&1 &
  sleep 5
  XP=$(pgrep -f "^Xephyr $3 " | head -1)
  echo "   Xephyr $3 ($2): pid ${XP:-none}; $(head -2 $LG/xephyr-$1.log | tr '\n' ' ')"
  [ -n "$XP" ] && echo "   mapped shmoverride.so: $(grep -m1 shmoverride /proc/$XP/maps | awk '{print "inode " $5 " " $6}'); installed file: inode $(stat -c %i /usr/lib64/qubes-gui-daemon/shmoverride.so)"
  echo "   shm.id: $(ls /var/run/qubes/shm.id.${3#:} 2>&1 | cut -c1-70)"
}
run_case(){ # $1 tag, $2 noprivcmd|privcmd
  xeph $1 $2 :18
  pkill -f "qubes-guid -N $VM "; sleep 1
  runuser -u user -- env DISPLAY=:18 /usr/bin/qubes-guid -f -N $VM -c 0xcc0000 -i /usr/share/icons/hicolor/128x128/devices/appvm-red.png -l 1 -q -C /var/run/qubes/guid-conf.$D -d $D > $LG/guid-$1.log 2>&1 &
  G=$!; sleep 4
  qvm-run -q $VM 'xterm -geometry 50x10+40+40 -bg yellow -title W2B-199 -e "echo qube window content; sleep 30"' & sleep 8
  echo "   qubes-guid running: $(kill -0 $G 2>/dev/null && echo yes || echo NO); qube windows on :18: $(runuser -u user -- env DISPLAY=:18 timeout 5 xdotool search --name W2B-199 2>/dev/null | wc -l)"
  bash $R/shot.sh $LG/shots/199-$1.png
  echo "   qubes-guid log:"; tail -n 3 $LG/guid-$1.log | sed 's/^/     /'
  echo "   Xephyr log:"; grep -vE '^\s*$|-open-' $LG/xephyr-$1.log | tail -n 5 | sed 's/^/     /'
  kill $G 2>/dev/null; pkill -f '^Xephyr :18 '; sleep 2
}
mfn_case(){ # $1 tag
  echo "-- live MFN probe, $1: installed shmoverride.so preloaded, privcmd gives EACCES"
  unshare -m --propagation private bash -c "mount --bind /run/w2b-noprivcmd /dev/xen/privcmd; runuser -u user -- env LD_PRELOAD=/usr/lib64/qubes-gui-daemon/shmoverride.so $U/mfnprobe :19" > $LG/mfnprobe-$1.log 2>&1
  echo "   exit status $?"; sed 's/^/   /' $LG/mfnprobe-$1.log
}
nognt_case(){ # $1 tag
  echo "-- no gntdev access, $1"
  xeph $1-nognt nognt :18
  echo "   Xephyr still running: $(pgrep -f '^Xephyr :18 ' >/dev/null && echo yes || echo NO)"
  grep -vE '^\s*$|-open-' $LG/xephyr-$1-nognt.log | tail -n 4 | sed 's/^/     /'
  pkill -f '^Xephyr :18 '; sleep 2
}

for arm in w2bmain w2b199 w2bmain-again; do
  echo; echo "######## $arm"; pset $R/rpms/${arm%-again}
  echo "-- X server without privcmd access"; run_case $arm-noprivcmd noprivcmd
  mfn_case $arm
  nognt_case $arm
done
echo; echo "######## regression, w2b199"; pset $R/rpms/w2b199
echo "-- X server with privcmd access"; run_case w2b199-privcmd privcmd
echo "-- smoke test: the qube's window on the real :0 session (the running dom0 Xorg keeps the shmoverride.so it loaded at boot)"
pkill -f "qubes-guid -N $VM "; sleep 1; asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 3
qvm-run -q $VM 'xterm -geometry 50x8+120+120 -title W2B-199-smoke -e "sleep 20"' & sleep 6
echo "   qubes-guid for the qube on :0: $(pgrep -f "qubes-guid -N $VM " >/dev/null && echo running || echo NO); windows: $(asuser timeout 5 xdotool search --name W2B-199-smoke 2>/dev/null | wc -l)"
bash $R/shot.sh $LG/shots/199-smoke-dom0.png
