#!/bin/bash
# #198 (mic detach with a stalled reader) and #200 (command flood / post-drain cork) on dom0 pacat-simple-vchan from RPM builds
source /root/e2e/L2/lib.sh
VM=e2e-l2-aud; LG=$B/logs; mkdir -p $LG
hdr "qubes-gui-daemon#198 head be749abed847 / #200 head 91b48a02a2d0"
rpm -q pipewire pipewire-pulseaudio pulseaudio-libs
qvm-start $VM 2>/dev/null; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D audiovm=$(qvm-prefs $VM audiovm)"
sha256sum $B/harness/l2pa_guest /var/tmp/l2e/painject.py
qvm-run -p -u root --no-gui $VM 'cat > /tmp/l2pa_guest && chmod 0755 /tmp/l2pa_guest' < $B/harness/l2pa_guest
qvm-run -p -u user --no-gui $VM 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber; sleep 0.5; pgrep -a "pipewire|wireplumber" || echo GUEST_AUDIO_STOPPED'
inj(){ runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 python3 /var/tmp/l2e/painject.py $1 $2; }
start_pacat(){ # $1 tag
  pkill -f "pacat-simple-vchan -l $D " ; sleep 0.5
  runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-$1.log 2>&1 &
  PP=$!; sleep 2; echo "   pacat pid $PP exe sha $(sha256sum /proc/$PP/exe 2>/dev/null | cut -c1-16) rss_kB=$(ps -o rss= -p $PP)"
}
mic_case(){ # $1 build
  echo "-- mic case, build $1: guest reads 64 B per 100 ms for 14 s (stalled reader), then fast for 8 s"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest mic 14 8' > $LG/198-guest-$1.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 198-$1
  ( for i in $(seq 1 600); do echo "$(date +%s.%N | cut -c1-14) $(qubesdb-read /audio-input/$VM 2>/dev/null)"; sleep 0.02; done ) > $LG/198-qdb-$1.log &
  QP=$!
  qvm-device mic attach $VM dom0:mic; echo "   $(date +%T.%N | cut -c1-12) mic attached: $(qvm-device mic ls | grep $VM | tr -s ' ')"
  sleep 0.5; inj 0x11 3 | sed 's/^/   /'
  qvm-device mic detach $VM dom0:mic; DT=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) mic detached: qvm-device mic ls: '$(qvm-device mic ls | grep -c $VM) attached'"
  sleep 2; echo "   $(date +%T.%N | cut -c1-12) injecting 0x5A for 5 s (all of it after detach)"; inj 0x5a 5 | sed 's/^/   /'
  wait $GP; kill $QP 2>/dev/null
  echo "   guest:"; grep -E "CONNECTED|SENT|RESULT" $LG/198-guest-$1.log | sed 's/^/     /'; grep "^T " $LG/198-guest-$1.log | awk 'NR%4==0' | sed 's/^/     /' | tail -12
  F=$(awk -v d=$DT '$1>=d && $2=="0"{print $1; exit}' $LG/198-qdb-$1.log); echo "   /audio-input/$VM went to 0 at $( [ -n "$F" ] && echo "detach+$(echo "($F-$DT)*1000" | bc | cut -d. -f1) ms" || echo never) (QubesDB samples every 20 ms)"
  echo "   pacat log tail:"; tail -n 6 $LG/pacat-198-$1.log | sed 's/^/     /'
  pkill -f "pacat-simple-vchan -l $D "; sleep 0.5
}
flood_case(){ # $1 build
  echo "-- flood case, build $1: 500000 UNCORK commands"
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest flood 500000' > $LG/200-flood-guest-$1.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 200f-$1; R0=$(ps -o rss= -p $PP)
  wait $GP; R1=$(ps -o rss= -p $PP 2>/dev/null)
  echo "   guest: $(grep SENT $LG/200-flood-guest-$1.log)"; echo "   pacat RSS before ${R0} kB, after ${R1:-exited} kB, growth $(( ${R1:-0} - R0 )) kB; log lines: $(wc -l < $LG/pacat-200f-$1.log)"
  pkill -f "pacat-simple-vchan -l $D "; sleep 0.5
}
postdrain_case(){ # $1 build
  echo "-- post-drain case, build $1: close playback vchan, then CORK/UNCORK"
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest postdrain' > $LG/200-pd-guest-$1.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 200pd-$1
  wait $GP; sleep 1; wait $PP; echo "   pacat exit status: $?"
  echo "   guest: $(grep -E 'CLOSED|SENT|closed' $LG/200-pd-guest-$1.log | tr '\n' ' ')"
  echo "   pacat log tail:"; tail -n 5 $LG/pacat-200pd-$1.log | sed 's/^/     /'
  coredumpctl list --no-pager --since "-2min" 2>/dev/null | grep pacat | sed 's/^/   coredump: /'
}
for build in gdmain gd198; do echo; echo "######## build $build"; gset $build; mic_case $build; done
for build in gdmain gd200; do echo; echo "######## build $build"; gset $build; flood_case $build; postdrain_case $build; done
echo; echo "######## regression: real qube PipeWire agent, playback and mic through PR builds"
qvm-run -p -u user --no-gui $VM 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user unmask --runtime pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service; XDG_RUNTIME_DIR=/run/user/1000 systemctl --user start pipewire.socket pipewire-pulse.socket wireplumber.service; sleep 2; XDG_RUNTIME_DIR=/run/user/1000 systemctl --user is-active pipewire wireplumber | tr "\n" " "'
echo
for build in gd198 gd200; do
  gset $build; start_pacat reg-$build
  qvm-device mic attach $VM dom0:mic
  ( sleep 1; inj 0x11 3 >/dev/null ) &
  OUT=$(qvm-run -p -u user --no-gui $VM 'XDG_RUNTIME_DIR=/run/user/1000 timeout 4 pw-record --format s16 --rate 44100 --channels 2 - 2>/dev/null | od -An -v -tx1 | tr -s " " "\n" | sort | uniq -c | sort -rn | head -2 | tr "\n" " "; XDG_RUNTIME_DIR=/run/user/1000 timeout 3 pw-play --format s16 --rate 44100 --channels 2 /dev/urandom 2>/dev/null; echo play-rc=$?')
  wait; qvm-device mic detach $VM dom0:mic
  echo "   $build: qube recorded byte histogram (top 2): $OUT"
  echo "   $build: dom0 PipeWire saw a playback stream from the qube: $(grep -c 'Stream' $LG/pacat-reg-$build.log) stream log lines; pacat alive: $(kill -0 $PP && echo yes)"
  tail -n 4 $LG/pacat-reg-$build.log | sed 's/^/     /'
done
restore_stock
pkill -f "pacat-simple-vchan -l $D "; qvm-shutdown --wait $VM; echo "qube $VM shut down"
