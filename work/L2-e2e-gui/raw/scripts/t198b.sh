#!/bin/bash
# #198/#200 rerun: clean pacat start for the stock mic case, peak-RSS sampling for the flood, regression with the qube's real PipeWire agent
source /root/e2e/L2/lib.sh
L2Q="e2e-l2-aud"
VM=e2e-l2-aud; LG=$B/logs; mkdir -p $LG
hdr "qubes-gui-daemon#198 head be749abed847 / #200 head 91b48a02a2d0 (rerun b)"
rpm -q pipewire pipewire-pulseaudio pulseaudio-libs
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D audiovm=$(qvm-prefs $VM audiovm)"
sha256sum $B/harness/l2pa_guest /var/tmp/l2e/painject.py
qvm-run -p -u root --no-gui $VM 'cat > /tmp/l2pa_guest && chmod 0755 /tmp/l2pa_guest' < $B/harness/l2pa_guest
stop_guest_audio(){ qvm-run -p -u user --no-gui $VM 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber; sleep 0.5; pgrep -a "pipewire|wireplumber" || echo GUEST_AUDIO_STOPPED'; }
inj(){ runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 python3 /var/tmp/l2e/painject.py $1 $2; }
kill_pacat(){ pkill -f "pacat-simple-vchan -l $D " ; sleep 1; pgrep -f "pacat-simple-vchan -l $D " >/dev/null && { pkill -9 -f "pacat-simple-vchan -l $D "; sleep 1; }; }
start_pacat(){ # $1 tag ; guest must already listen
  runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-$1.log 2>&1 &
  sleep 2; PP=$(pgrep -u user -f "^/usr/bin/pacat-simple-vchan -l $D " | head -1)
  echo "   pacat pid $PP exe=$(readlink /proc/$PP/exe) sha256=$(sha256sum /proc/$PP/exe | cut -c1-16) rss_kB=$(ps -o rss= -p $PP)"
}
stop_guest_audio
kill_pacat
mic_case(){
  echo "-- mic case, build $1: guest reads 64 B per 100 ms for 14 s (stalled reader), then fast for 8 s"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest mic 14 8' > $LG/198b-guest-$1.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 198b-$1
  ( for i in $(seq 1 600); do echo "$(date +%s.%N | cut -c1-14) $(qubesdb-read /audio-input/$VM 2>/dev/null)"; sleep 0.02; done ) > $LG/198b-qdb-$1.log & QP=$!
  qvm-device mic attach $VM dom0:mic; echo "   $(date +%T.%N | cut -c1-12) mic attached: $(qvm-device mic ls | grep $VM | tr -s ' ')"
  sleep 0.5; inj 0x11 3 | sed 's/^/   /'
  qvm-device mic detach $VM dom0:mic; DT=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) mic detached; qvm-device mic ls shows $(qvm-device mic ls | grep -c $VM) attachment"
  sleep 2; echo "   $(date +%T.%N | cut -c1-12) injecting 0x5A for 5 s (all of it after detach)"; inj 0x5a 5 | sed 's/^/   /'
  wait $GP; kill $QP 2>/dev/null
  echo "   guest:"; grep -E "CONNECTED|SENT|RESULT" $LG/198b-guest-$1.log | sed 's/^/     /'; grep "^T " $LG/198b-guest-$1.log | awk 'NR%4==0' | sed 's/^/     /'
  F=$(awk -v d=$DT '$1>=d && $2=="0"{print $1; exit}' $LG/198b-qdb-$1.log); echo "   /audio-input/$VM values seen: $(awk '{print $2}' $LG/198b-qdb-$1.log | uniq | tr '\n' ' '); went to 0 at $( [ -n "$F" ] && echo "detach+$(echo "($F-$DT)*1000" | bc | cut -d. -f1) ms" || echo never)"
  echo "   pacat log:"; sed 's/^/     /' $LG/pacat-198b-$1.log | head -30
  kill_pacat
}
flood_case(){
  echo "-- flood case, build $1: 500000 UNCORK commands"; kill_pacat
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest flood 500000' > $LG/200b-flood-guest-$1.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 200bf-$1; R0=$(ps -o rss= -p $PP); MAX=$R0
  while kill -0 $PP 2>/dev/null; do r=$(ps -o rss= -p $PP 2>/dev/null); [ -n "$r" ] && [ $r -gt $MAX ] && MAX=$r; sleep 0.2; kill -0 $GP 2>/dev/null || break; done
  wait $GP
  echo "   guest: $(grep SENT $LG/200b-flood-guest-$1.log)"; echo "   pacat RSS at start ${R0} kB, peak while the qube was connected ${MAX} kB (growth $((MAX-R0)) kB); pacat log lines: $(wc -l < $LG/pacat-200bf-$1.log); 'Stream uncork' lines: $(grep -c 'Stream uncork' $LG/pacat-200bf-$1.log)"
  kill_pacat
}
for b in gdmain gd198; do echo; echo "######## build $b"; gset $b; mic_case $b; done
for b in gdmain gd200; do echo; echo "######## build $b"; gset $b; flood_case $b; done
echo; echo "######## regression: the qube's real PipeWire agent (pipewire-qubes) with the PR builds"
qvm-run -p -u user --no-gui $VM 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user unmask --runtime pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service; XDG_RUNTIME_DIR=/run/user/1000 systemctl --user start pipewire.socket pipewire-pulse.socket wireplumber.service; sleep 2; XDG_RUNTIME_DIR=/run/user/1000 systemctl --user is-active pipewire wireplumber | tr "\n" " "'; echo
for b in gd198 gd200; do
  gset $b; kill_pacat; start_pacat reg-$b
  qvm-device mic attach $VM dom0:mic
  ( sleep 1.5; inj 0x11 3 >/dev/null ) & IJ=$!
  OUT=$(qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 5 parecord --raw --format=s16le --rate=44100 --channels=2 /tmp/rec.raw; echo "recorded $(wc -c < /tmp/rec.raw) bytes, 0x11 bytes: $(od -An -v -tx1 /tmp/rec.raw | tr -s " " "\n" | grep -c "^11$")"; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "paplay ran (exit $? from timeout = played 3 s)"')
  wait $IJ; qvm-device mic detach $VM dom0:mic
  echo "   $b: in the qube: $OUT"
  echo "   $b: pacat still running: $(kill -0 $PP 2>/dev/null && echo yes || echo no); pacat log:"; grep -vE "^\s*$" $LG/pacat-reg-$b.log | tail -n 8 | sed 's/^/     /'
  kill_pacat
done
restore_stock
qvm-shutdown --wait $VM; echo "qube $VM shut down"
