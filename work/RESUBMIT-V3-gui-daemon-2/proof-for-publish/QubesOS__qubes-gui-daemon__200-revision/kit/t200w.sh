#!/bin/bash
# t200w.sh: qubes-gui-daemon#200 revision on this dom0; main, the revision, main again (root, takes LOCK)
set -u
source /root/e2e/RCGDW2B/w2b-lib.sh
exec > >(tee -a $LG/t200w.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3600 9 || { echo "LOCK busy"; echo T200W-DONE; exit 3; }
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
  echo T200W-DONE
}
trap finish EXIT

env_line
echo "   $(rpm -q pipewire pipewire-pulseaudio pulseaudio-libs | tr '\n' ' ')"
stock_check || exit 4
sl "SWAP START: qubes-audio-daemon set (w2bmain, w2b200, w2bmain), throwaway qube $VM"
SWAPPED=1
user_tools
new_qube
qvm-run -p -u root --no-gui $VM 'cat > /tmp/l2pa_guest && chmod 0755 /tmp/l2pa_guest' < $R/bin/l2pa_guest
echo "   test program sha256 $(sha256sum $R/bin/l2pa_guest | cut -c1-16); in the qube: $(qvm-run -p --no-gui $VM 'sha256sum /tmp/l2pa_guest | cut -c1-16; ldd /tmp/l2pa_guest | grep -c "not found"' | tr '\n' ' ')(missing libraries)"
stop_guest_audio(){ qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber; sleep 0.5; pgrep -a "pipewire|wireplumber" || echo "   the qube audio agent is stopped"'; }
start_guest_audio(){ qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user unmask --runtime pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; systemctl --user start pipewire.socket pipewire-pulse.socket wireplumber.service; sleep 2; echo "   the qube audio agent: $(systemctl --user is-active pipewire wireplumber | tr "\n" " ")"'; }
inj(){ runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 python3 $U/painject.py $1 $2; }
start_pacat(){ # $1 tag
  runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-$1.log 2>&1 &
  RP=$!; sleep 2; PP=$(pgrep -u user -f "^/usr/bin/pacat-simple-vchan -l $D " | head -1)
  echo "   pacat-simple-vchan pid ${PP:-none} sha256 $(sha256sum /proc/$PP/exe 2>/dev/null | cut -c1-16) rss ${PP:+$(ps -o rss= -p $PP)} kB"
}
postdrain_case(){ # $1 arm, $2 cork|uncork
  echo "-- post-drain, $1: the qube closes its playback vchan, then sends only $2 commands"
  kill_pacat
  local since; since=$(date '+%Y-%m-%d %H:%M:%S')
  qvm-run -p --no-gui $VM "/tmp/l2pa_guest postdrain $2" > $LG/200-pd-$2-guest-$1.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 200pd-$2-$1
  wait $GP
  for i in $(seq 1 30); do kill -0 $RP 2>/dev/null || break; sleep 0.5; done
  if kill -0 $RP 2>/dev/null; then echo "   pacat-simple-vchan still running after 15 s"; else wait $RP; echo "   pacat-simple-vchan exit status $?"; fi
  echo "   qube: $(grep -E 'CLOSED|SENT|closed' $LG/200-pd-$2-guest-$1.log | tr '\n' ' ')"
  echo "   pacat-simple-vchan log, last lines:"; tail -n 5 $LG/pacat-200pd-$2-$1.log | sed 's/^/     /'
  echo "   core dumps since the case started: $(coredumpctl list --no-pager --no-legend --since "$since" /usr/bin/pacat-simple-vchan 2>/dev/null | wc -l)"
  echo "   pidfile /var/run/qubes/pacat.$D: $( [ -e /var/run/qubes/pacat.$D ] && echo present || echo absent)"
  asuser /usr/bin/qvm-start-daemon $VM >/dev/null 2>&1; sleep 2
  echo "   after qvm-start-daemon $VM: audio daemon for the qube $(pgrep -f "pacat-simple-vchan -l $D $VM" >/dev/null && echo running || echo 'not running')"
  kill_pacat
}
flood_case(){ # $1 arm
  echo "-- flood, $1: 5 rounds of 100000 UNCORK commands, 4 s pause after each"
  kill_pacat
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest flood 100000 5 4' 2>&1 | while IFS= read -r l; do echo "$(date +%s.%N | cut -c1-14) $l"; done > $LG/200-flood-guest-$1.log &
  GP=$!; sleep 1.5; start_pacat 200f-$1
  ( while kill -0 $PP 2>/dev/null; do echo "$(date +%s.%N | cut -c1-14) $(ps -o rss= -p $PP)"; sleep 0.2; done ) > $LG/200-flood-rss-$1.log 2>/dev/null &
  SP=$!
  wait $GP; kill $SP 2>/dev/null
  python3 - $LG/200-flood-guest-$1.log $LG/200-flood-rss-$1.log <<'PY'
import sys
guest = [l.split() for l in open(sys.argv[1]) if " ROUND " in l]
rss = [(float(t), int(v)) for t, v in (l.split() for l in open(sys.argv[2]) if len(l.split()) == 2)]
if not rss:
    sys.exit("   no RSS samples")
print("   RSS before the first round: %d kB" % rss[0][1])
for g in guest:
    t = float(g[0]) + 3.5
    before = [v for s, v in rss if s <= t]
    print("   round %s: %s UNCORK sent by %s s; RSS 3.5 s later %s kB" % (g[2], g[4], g[7], before[-1] if before else "-"))
print("   peak RSS %d kB" % max(v for _, v in rss))
PY
  echo "   'Stream uncork' log lines: $(grep -c 'Stream uncork' $LG/pacat-200f-$1.log)"
  kill_pacat
}
regression_case(){ # $1 arm
  echo "-- must keep working, $1: the qube's own PipeWire agent"
  start_guest_audio
  kill_pacat; start_pacat reg-$1
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "   playback 1: paplay exit $? (124 = played until the 3 s timeout)"; sleep 4; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "   playback 2: paplay exit $?"'
  qvm-device mic attach $VM dom0:mic; ( sleep 1.5; inj 0x11 3 >/dev/null ) & IJ=$!
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 5 parecord --raw --format=s16le --rate=44100 --channels=2 /tmp/rec.raw; echo "   microphone: recorded $(wc -c < /tmp/rec.raw) bytes, $(od -An -v -tx1 /tmp/rec.raw | tr -s " " "\n" | grep -c "^11$") of them the 0x11 test signal"'
  wait $IJ; qvm-device mic detach $VM dom0:mic
  qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user restart pipewire.service pipewire-pulse.service wireplumber.service; sleep 4; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "   playback after restarting the qube audio agent: paplay exit $?"'
  sleep 1
  echo "   pacat-simple-vchan pid $PP still running: $(kill -0 $PP 2>/dev/null && echo yes || echo no)"
  echo "   pacat-simple-vchan log, cork and stream lines:"; grep -E 'Stream|Cork|drain|uncork|vchan_is_eof|terminated|Recording|audio-input|Connected|Reconnect' $LG/pacat-reg-$1.log | tail -n 26 | sed 's/^/     /'
  kill_pacat
  stop_guest_audio
}

stop_guest_audio
for arm in w2bmain w2b200 w2bmain-again; do
  echo; echo "######## $arm"; pset $R/rpms/${arm%-again}
  postdrain_case $arm cork
  postdrain_case $arm uncork
  flood_case $arm
  [ $arm = w2bmain-again ] || regression_case $arm
done
