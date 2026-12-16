#!/bin/bash
# t198f.sh: qubes-gui-daemon#198 revision end to end on this dom0: main, the revision, main again
set -u
R=/root/e2e/run; VM=mic-test; LG=$R/logs; mkdir -p $LG
exec > >(tee -a $LG/t198f.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3000 9 || { echo "LOCK busy"; echo T198F-DONE; exit 3; }
sl(){ echo "$(date -u +%FT%TZ) gui-daemon-revision $*" >> /root/e2e/SWAP.log; }
asuser(){ runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 "$@"; }
ms(){ echo "($1-$2)*1000" | bc | cut -d. -f1; }
pkgs(){ echo "   $(rpm -q qubes-audio-daemon qubes-audio-dom0 qubes-gui-daemon | tr '\n' ' ')"; echo "   /usr/bin/pacat-simple-vchan sha256 $(sha256sum /usr/bin/pacat-simple-vchan | cut -c1-16)"; }
pset(){
  local list=() f n
  for f in "$1"/*.rpm; do n=$(rpm -qp --qf '%{NAME}' "$f" 2>/dev/null); rpm -q "$n" >/dev/null 2>&1 && list+=("$f"); done
  rpm -Uvh --oldpackage --replacepkgs "${list[@]}" 2>&1 | grep -E 'rror|fail|onflict' | sed 's/^/   /'
  pkgs
}
restore(){
  echo "-- restore stock packages"
  pset $R/stock >/dev/null
  for f in $R/stock/*.rpm; do n=$(rpm -qp --qf '%{NAME}' $f); [ "$(rpm -qp --qf '%{SHA256HEADER}' $f)" = "$(rpm -q --qf '%{SHA256HEADER}' $n)" ] && echo "   OK   $(rpm -q $n)" || echo "   DIFF $(rpm -q $n)"; done
  for p in qubes-gui-daemon qubes-audio-daemon qubes-audio-dom0 qubes-gui-dom0 qubes-gui-daemon-selinux; do echo "   rpm -V $p: $(rpm -V $p >/dev/null 2>&1 && echo clean || rpm -V $p | head -3)"; done
}
kill_pacat(){ pkill -f "pacat-simple-vchan .*$D $VM" ; sleep 1; pgrep -f "pacat-simple-vchan .*$D $VM" >/dev/null && { pkill -9 -f "pacat-simple-vchan .*$D $VM"; sleep 1; }; }
finish(){
  kill_pacat; qvm-device mic detach $VM dom0:mic >/dev/null 2>&1
  restore
  sl "SWAP END restored stock: $(rpm -q qubes-audio-daemon) pacat sha256=$(sha256sum /usr/bin/pacat-simple-vchan | cut -c1-16) rpm-V=$(rpm -V qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 qubes-audio-dom0 >/dev/null 2>&1 && echo clean || echo DIRTY)"
  qvm-shutdown -q --wait --timeout 60 $VM 2>/dev/null; qvm-remove -q -f $VM 2>/dev/null; rm -rf /var/tmp/run
  echo "-- throwaway qube removed: $(qvm-check -q $VM 2>/dev/null && echo NO || echo yes)"
  sl "END: qube $VM removed, packages restored"
  echo T198F-DONE
}
trap finish EXIT

echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(cat /etc/qubes-release) dom0 kernel $(uname -r) xen $(xl info | awk '/xen_version/{print $3}') KSM run=$(cat /sys/kernel/mm/ksm/run)"
echo "   $(rpm -q pipewire pipewire-pulseaudio pulseaudio-libs | tr '\n' ' ')"
pkgs
sl "START: dom0 package swap of the qubes-gui-daemon set (rcmain, rc198), throwaway qube $VM"
echo "dom0 PipeWire: sinks: $(asuser wpctl status | sed -n '/Sinks:/,/Sources:/p' | grep -E '[0-9]+\.' | tr -s ' ' | tr '\n' ';') sources: none, so recording uses the sink's monitor"
qvm-check -q $VM 2>/dev/null || qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $VM
qvm-start -q $VM 2>/dev/null; D=$(qvm-prefs $VM xid)
echo "qube $VM: template fedora-44-xfce, no network, domid $D, audiovm $(qvm-prefs $VM audiovm)"
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/pa_guest && chmod 0755 /tmp/pa_guest' < $R/bin/pa_guest
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/markdet.py && chmod 0644 /tmp/markdet.py' < $R/markdet.py
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q pipewire pipewire-qubes 2>/dev/null | tr "\n" " "')"
(cd $R && sha256sum bin/pa_guest painject2.py markdet.py t198f.sh | sed 's/^/   /')
for t in rcmain rc198; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT)"; done

mkdir -p /var/tmp/run && install -m 0644 $R/painject2.py /var/tmp/run/painject2.py && chmod 0755 /var/tmp/run
inj(){ asuser python3 /var/tmp/run/painject2.py "$@" | sed 's/^/   /'; }
guest_audio(){ # stop|start the qube's own PipeWire
  if [ $1 = stop ]; then
    qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber; sleep 0.5; pgrep -a "pipewire|wireplumber" || echo "   qube PipeWire stopped, test program takes its place"'
  else
    qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user unmask --runtime pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service; systemctl --user start pipewire.socket pipewire-pulse.socket wireplumber.service; sleep 2; echo "   qube PipeWire: $(systemctl --user is-active pipewire wireplumber | tr "\n" " ")"'
  fi
}
start_pacat(){ # $1 tag, $2.. extra options
  local tag=$1; shift
  asuser /usr/bin/pacat-simple-vchan "$@" -l $D $VM > $LG/pacat-$tag.log 2>&1 &
  sleep 2; PP=$(pgrep -u user -f "^/usr/bin/pacat-simple-vchan .*-l $D $VM" | head -1)
  echo "   pacat $* -l pid $PP sha256 $(sha256sum /proc/$PP/exe | cut -c1-16)"
}
qdb_poll(){ ( for i in $(seq 1 $1); do echo "$(date +%s.%N | cut -c1-14) $(qubesdb-read /audio-input/$VM 2>/dev/null)"; sleep 0.02; done ) > $LG/qdb-$2.log & QP=$!; }
qdb_zero(){ local F; F=$(awk -v d=$2 '$1>=d && $2=="0"{print $1; exit}' $LG/qdb-$1.log); [ -n "$F" ] && echo "detach+$(ms $F $2) ms" || echo "not within the poll"; }
show_guest(){ grep -E "CONNECTED|RESULT|JUMP|closed|error" $LG/g-$1.log | sed 's/^/     /'; }

mic_case(){ # $1 tag, $2 guest args, $3 reattach 0|1
  echo "-- $1: guest 'mic $2'$( [ $3 = 1 ] && echo ', reattached during the stall')"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat
  qvm-run -p --no-gui $VM "/tmp/pa_guest mic $2" > $LG/g-$1.log 2>&1 & GP=$!
  sleep 1.5; start_pacat $1; qdb_poll ${4:-1100} $1
  qvm-device mic attach $VM dom0:mic; echo "   $(date +%T.%N | cut -c1-12) mic attached"
  sleep 0.5; inj 0x11 3
  qvm-device mic detach $VM dom0:mic; DT=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) mic detached (qvm-device returned)"
  if [ $3 = 1 ]; then
    inj 0x5a 3; sleep 1; qvm-device mic attach $VM dom0:mic; echo "   $(date +%T.%N | cut -c1-12) mic attached again"; inj 0x11 2
  else
    sleep 2; inj 0x5a 5
  fi
  wait $GP; kill $QP 2>/dev/null
  echo "   guest:"; show_guest $1
  echo "   /audio-input/$VM after the detach: $(qdb_zero $1 $DT) (values seen: $(awk '{print $2}' $LG/qdb-$1.log | uniq | tr '\n' ' '))"
  echo "   pacat log:"; grep -E "audio-input|terminated|Recording|ready|Buffer metrics|Overrun" $LG/pacat-$1.log | head -12 | sed 's/^/     /'
  kill_pacat
}
ramp_case(){ # $1 tag, $2 guest ramp args
  echo "-- $1: guest 'ramp $2' (slow s, stall s, fast s, bytes per 100 ms), triangle wave injected the whole time"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat
  ( inj tri 30 > $LG/inj-$1.log ) & IP=$!
  sleep 1; qvm-run -p --no-gui $VM "/tmp/pa_guest ramp $2" > $LG/g-$1.log 2>&1 & GP=$!
  sleep 1.5; start_pacat $1; qvm-device mic attach $VM dom0:mic
  wait $GP; qvm-device mic detach $VM dom0:mic; kill $IP 2>/dev/null; pkill -f "painject2.py tri" 2>/dev/null
  echo "   guest:"; show_guest $1; grep "^T " $LG/g-$1.log | awk 'NR%2==0' | sed 's/^/     /'
  kill_pacat
}
nmode_case(){ # $1 tag
  echo "-- $1: pacat -n (discard), guest 'mic 5 3 0' (no reads for 5 s, then fast)"
  guest_audio stop; qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat
  qvm-run -p --no-gui $VM "/tmp/pa_guest mic 5 3 0" > $LG/g-$1.log 2>&1 & GP=$!
  sleep 1.5; start_pacat $1 -n; qvm-device mic attach $VM dom0:mic; inj 0x11 5
  echo "   pacat alive while the test program is still connected: $(kill -0 $PP 2>/dev/null && echo yes || echo no)"
  wait $GP; qvm-device mic detach $VM dom0:mic
  echo "   guest:"; show_guest $1
  echo "   'Overrun: discarding' lines: $(grep -c 'Overrun: discarding' $LG/pacat-$1.log)"
  kill_pacat
}
long_case(){ # $1 tag
  echo "-- $1: guest 'mic 35 3 0' (no reads for 35 s), audio injected the whole time; pacat RSS (kB) and CPU time (ticks) every 5 s"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat
  qvm-run -p --no-gui $VM "/tmp/pa_guest mic 35 3 0" > $LG/g-$1.log 2>&1 & GP=$!
  sleep 1.5; start_pacat $1; qvm-device mic attach $VM dom0:mic
  ( inj 0x11 37 > $LG/inj-$1.log ) & IP=$!
  S=""; for i in $(seq 0 8); do S="$S $((i*5))s:rss=$(ps -o rss= -p $PP | tr -d ' '),cpu=$(awk '{print $14+$15}' /proc/$PP/stat)"; sleep 5; done
  wait $GP; qvm-device mic detach $VM dom0:mic; kill $IP 2>/dev/null; pkill -f "painject2.py 0x11" 2>/dev/null
  echo "  $S"; echo "   guest:"; show_guest $1
  echo "   pacat log: $(grep -m1 'Buffer metrics' $LG/pacat-$1.log)"
  kill_pacat
}
restart_cases(){ # $1 tag
  echo "-- $1: PipeWire restart in dom0 while recording, then the test program exits and starts again (pacat reconnects)"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat
  qvm-run -p --no-gui $VM "/tmp/pa_guest mic 0 12 4096" > $LG/g-$1-a.log 2>&1 & GP=$!
  sleep 1.5; start_pacat $1; qvm-device mic attach $VM dom0:mic
  ( inj 0x11 3; sleep 0.5 ) ; asuser systemctl --user restart pipewire pipewire-pulse wireplumber; echo "   $(date +%T) dom0 PipeWire restarted"; sleep 2; inj 0x11 3
  wait $GP; echo "   guest, first run:"; show_guest $1-a; grep "^T " $LG/g-$1-a.log | awk 'NR%4==0' | sed 's/^/     /'
  sleep 2; qvm-run -p --no-gui $VM "/tmp/pa_guest mic 0 6 4096" > $LG/g-$1-b.log 2>&1 & GP=$!
  sleep 2; inj 0x11 3; wait $GP
  echo "   guest, second run after the first exited: "; show_guest $1-b
  echo "   pacat same pid: $(kill -0 $PP 2>/dev/null && echo yes || echo no); pacat log:"; grep -E "eof|reconnect|Connection|terminated|ready|audio-input" $LG/pacat-$1.log | head -14 | sed 's/^/     /'
  qvm-device mic detach $VM dom0:mic; kill_pacat
}
agent_cases(){ # $1 tag: the qube's real PipeWire agent
  echo "-- $1: the qube's own PipeWire agent: record, play, detach, attach, SIGSTOP"
  guest_audio stop; guest_audio start; sleep 3; kill_pacat; start_pacat $1; sleep 2; echo "   pacat connected: $(grep -c 'Stream successfully created' $LG/pacat-$1.log) stream(s) created, alive $(kill -0 $PP 2>/dev/null && echo yes || echo no)"
  qvm-device mic attach $VM dom0:mic
  ( sleep 1.5; inj 0x11 3 >/dev/null ) & IJ=$!
  OUT=$(qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 5 parecord --raw --format=s16le --rate=44100 --channels=2 /tmp/rec.raw; echo "recorded $(wc -c < /tmp/rec.raw) bytes, 0x11 bytes: $(od -An -v -tx1 /tmp/rec.raw | tr -s " " "\n" | grep -c "^11$")"; timeout 3 paplay --raw --format=s16le --rate=44100 --channels=2 /dev/urandom; echo "paplay exit $? (124 = played the full 3 s)"')
  wait $IJ; echo "   in the qube: $OUT"
  qvm-device mic detach $VM dom0:mic; sleep 1; qvm-device mic attach $VM dom0:mic
  ( sleep 1.5; inj 0x11 2 >/dev/null ) & IJ=$!
  OUT=$(qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; timeout 4 parecord --raw --format=s16le --rate=44100 --channels=2 /tmp/rec2.raw; echo "after detach and attach: recorded $(wc -c < /tmp/rec2.raw) bytes, 0x11 bytes: $(od -An -v -tx1 /tmp/rec2.raw | tr -s " " "\n" | grep -c "^11$")"')
  wait $IJ; echo "   in the qube: $OUT"
  qvm-run -q -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; nohup timeout 20 parecord --raw --format=s16le --rate=44100 --channels=2 /tmp/rec3.raw >/dev/null 2>&1 &'
  sleep 2; qvm-run -q -u user --no-gui $VM 'pkill -STOP -x pipewire'; echo "   $(date +%T) SIGSTOP to the qube's pipewire (the process that holds the record vchan)"
  inj 0x11 2; qdb_poll 150 $1-stop
  qvm-device mic detach $VM dom0:mic; DT=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) mic detached"
  sleep 3; kill $QP 2>/dev/null
  echo "   qubesdb-read /audio-input/$VM while the qube's pipewire is stopped: $(qdb_zero $1-stop $DT)"
  qvm-run -q -u user --no-gui $VM 'pkill -CONT -x pipewire; pkill parecord'
  echo "   pacat alive: $(kill -0 $PP 2>/dev/null && echo yes || echo no); pacat log:"; grep -E "audio-input|terminated|Recording" $LG/pacat-$1.log | tail -8 | sed 's/^/     /'
  kill_pacat; guest_audio stop
}

agent_stall_case(){ # $1 tag: the qube's PipeWire agent stops reading for 30 s while an application records
  echo "-- $1: the qube's own PipeWire agent stopped for 30 s (SIGSTOP) while parecord runs; delay of a marker played 8 s after it continues"
  guest_audio stop; guest_audio start; sleep 3; kill_pacat; start_pacat $1; sleep 2
  qvm-device mic attach $VM dom0:mic
  qvm-run -q -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; nohup sh -c "timeout 95 parecord --raw --format=s16le --rate=44100 --channels=2 --latency-msec=20 | python3 /tmp/markdet.py > /tmp/markdet.log 2>&1" >/dev/null 2>&1 &'
  sleep 4; TA=$(date +%s.%N | cut -c1-14); inj 0x11 1
  sleep 2; qvm-run -q -u user --no-gui $VM 'pkill -STOP -x pipewire'; echo "   $(date +%T) SIGSTOP to the qube's pipewire"
  sleep 30; qvm-run -q -u user --no-gui $VM 'pkill -CONT -x pipewire'; echo "   $(date +%T) SIGCONT"
  sleep 8; TB=$(date +%s.%N | cut -c1-14); inj 0x5a 1
  sleep 42
  OUT=$(qvm-run -p -u user --no-gui $VM 'pkill parecord; sleep 1; cat /tmp/markdet.log')
  echo "$OUT" | sed 's/^/     /'
  A=$(echo "$OUT" | awk '$1=="MARK" && $2=="0x11"{print $3; exit}'); B=$(echo "$OUT" | awk '$1=="MARK" && $2=="0x5a"{print $3; exit}')
  if [ -n "$A" ] && [ -n "$B" ]; then
    echo "   marker played before the stall: seen in the qube $(ms $A $TA) ms after dom0 started playing it (includes the clock difference)"
    echo "   marker played after the stall:  seen in the qube $(ms $B $TB) ms after; delay added by the stall: $(( $(ms $B $TB) - $(ms $A $TA) )) ms"
  else
    echo "   marker not seen: before=[$A] after=[$B]"
  fi
  echo "   pacat alive: $(kill -0 $PP 2>/dev/null && echo yes || echo no)"
  qvm-device mic detach $VM dom0:mic; kill_pacat; guest_audio stop
}

guest_audio stop
for b in rcmain:rcmain:full rc198:rc198:full rcmain:rcmain-again:detach; do
  inst=${b%%:*}; rest=${b#*:}; tag=${rest%%:*}; what=${rest#*:}
  echo; echo "######## $tag ($(cat $R/rpms/$inst/BUILT))"
  sl "SWAP $inst ($tag)"; echo "-- install $inst"; pset $R/rpms/$inst
  mic_case $tag-stalled "14 8 0" 0
  mic_case $tag-reattach "14 8 0" 1
  mic_case $tag-slow37k-long "70 6 3724" 0 3400
  if [ $what = full ]; then
    ramp_case $tag-ramp-slow "6 0 4 64"
    ramp_case $tag-ramp-stall "2 3 6 17640"
    nmode_case $tag-n
    long_case $tag-long
    restart_cases $tag-restart
    agent_cases $tag-agent
    agent_stall_case $tag-agent-stall
  fi
done
