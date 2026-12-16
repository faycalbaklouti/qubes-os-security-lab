#!/bin/bash
# t200r.sh: qubes-gui-daemon#200, normal use with the qube's own PipeWire agent on main and on the revision, in a fresh qube (root, takes LOCK)
set -u
source /root/e2e/RCGDW2B/w2b-lib.sh
exec > >(tee -a $LG/t200r.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3600 9 || { echo "LOCK busy"; echo T200R-DONE; exit 3; }
SWAPPED=0; D=0
kill_pacat(){ pkill -f "pacat-simple-vchan -l $D $VM" ; sleep 1; pgrep -f "pacat-simple-vchan -l $D $VM" >/dev/null && { pkill -9 -f "pacat-simple-vchan -l $D $VM"; sleep 1; }; rm -f /var/run/qubes/pacat.$D; }
finish(){
  kill_pacat; qvm-device mic detach $VM dom0:mic >/dev/null 2>&1
  if [ $SWAPPED = 1 ]; then
    restore
    sl "SWAP END restored: $(pkgs)rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux >/dev/null 2>&1 && echo clean || echo DIRTY)"
  fi
  rm -rf $U
  drop_qube
  sl "END: qube $VM removed"
  echo T200R-DONE
}
trap finish EXIT
inj(){ runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 python3 $U/painject.py $1 $2; }
plog(){ grep -c -E "$1" $LG/pacat-r-$ARM.log; }
start_pacat(){
  local i n
  for n in 1 2 3; do
    runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-r-$ARM.log 2>&1 &
    for i in $(seq 1 30); do grep -q 'Connection to qube established' $LG/pacat-r-$ARM.log && break; sleep 0.5; done
    PP=$(pgrep -u user -f "^/usr/bin/pacat-simple-vchan -l $D " | head -1)
    if [ -n "$PP" ] && grep -q 'Connection to qube established' $LG/pacat-r-$ARM.log; then
      echo "   attempt $n: pacat-simple-vchan pid $PP sha256 $(sha256sum /proc/$PP/exe | cut -c1-16) connected to the qube"; return 0
    fi
    echo "   attempt $n: no connection: $(tail -n 2 $LG/pacat-r-$ARM.log | tr '\n' ' ')"; kill_pacat; sleep 3
  done
  return 1
}

env_line
echo "   $(rpm -q pipewire pipewire-pulseaudio pulseaudio-libs | tr '\n' ' ')"
stock_check || exit 4
sl "SWAP START: qubes-audio-daemon set (${ARMS:-w2bmain w2b200}), throwaway qube $VM"
SWAPPED=1
user_tools
for ARM in ${ARMS:-w2bmain w2b200}; do
  echo; echo "######## $ARM"; pset $R/rpms/$ARM
  drop_qube >/dev/null; new_qube
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user start pipewire.socket pipewire-pulse.socket wireplumber.service; sleep 5; echo "   the qube audio agent: $(systemctl --user is-active pipewire wireplumber | tr "\n" " ")"'
  kill_pacat
  start_pacat || { echo "   no connection after 3 attempts"; continue; }
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "   playback 1: paplay exit $? (124 = played until the 3 s timeout)"'
  echo "   dom0 side after playback 1: $(plog 'Stream started') 'Stream started' lines, $(plog 'Corking playback stream') cork lines"
  sleep 4
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "   playback 2: paplay exit $?"'
  sleep 1; echo "   dom0 side after playback 2: $(plog 'Stream started') 'Stream started' lines, $(plog 'Corking playback stream') cork lines, $(plog 'Stream uncork') uncork lines"
  qvm-device mic attach $VM dom0:mic; ( sleep 1.5; inj 0x11 3 >/dev/null ) & IJ=$!
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 5 parecord --raw --format=s16le --rate=44100 --channels=2 /tmp/rec.raw; echo "   microphone: recorded $(wc -c < /tmp/rec.raw) bytes, $(od -An -v -tx1 /tmp/rec.raw | tr -s " " "\n" | grep -c "^11$") of them the 0x11 test signal"'
  wait $IJ; qvm-device mic detach $VM dom0:mic
  echo "   dom0 side: $(plog 'Recording start') 'Recording start', $(plog 'Recording stop') 'Recording stop'"
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user restart pipewire.service pipewire-pulse.service wireplumber.service; sleep 5; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "   playback after restarting the qube audio agent: paplay exit $?"'
  sleep 1
  echo "   dom0 side: $(plog 'vchan_is_eof') 'vchan_is_eof', $(plog 'Connection to qube established') connections, $(plog 'Stream started') 'Stream started' lines"
  echo "   pacat-simple-vchan pid $PP still running: $(kill -0 $PP 2>/dev/null && echo yes || echo no); core dumps: $(coredumpctl list --no-pager --no-legend /usr/bin/pacat-simple-vchan 2>/dev/null | grep -c " $PP ")"
  echo "   pacat-simple-vchan log, stream lines:"; grep -E 'Stream (started|drain)|Corking|uncork|vchan_is_eof|terminated|Recording|audio-input|Connection to qube' $LG/pacat-r-$ARM.log | tail -n 24 | sed 's/^/     /'
  kill_pacat
done
