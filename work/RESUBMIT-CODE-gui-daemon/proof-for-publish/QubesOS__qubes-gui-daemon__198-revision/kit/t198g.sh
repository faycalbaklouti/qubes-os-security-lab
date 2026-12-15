#!/bin/bash
# t198g.sh: qubes-gui-daemon#198 revision with the qube's own PipeWire agent: the agent is stopped while an application records
set -u
R=/root/e2e/run; VM=mic-test; LG=$R/logs; mkdir -p $LG
exec > >(tee -a $LG/t198g.log) 2>&1
exec 9>/root/e2e/LOCK; flock -w 3000 9 || { echo "LOCK busy"; echo T198G-DONE; exit 3; }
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
  echo T198G-DONE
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
qvm-run -p -q --no-gui -u root $VM 'cat > /tmp/recmark.py && chmod 0644 /tmp/recmark.py' < $R/recmark.py
echo "qube packages: $(qvm-run -p --no-gui $VM 'rpm -q pipewire pipewire-qubes 2>/dev/null | tr "\n" " "')"
(cd $R && sha256sum painject2.py recmark.py t198g.sh | sed 's/^/   /')
for t in rcmain rc198; do echo "   rpms/$t: $(cat $R/rpms/$t/BUILT)"; done

mkdir -p /var/tmp/run && install -m 0644 $R/painject2.py /var/tmp/run/painject2.py && chmod 0755 /var/tmp/run
inj(){ asuser python3 /var/tmp/run/painject2.py "$@" | sed 's/^/   /'; }
guest_audio(){ # stop|start the qube's own PipeWire
  if [ $1 = stop ]; then
    qvm-run -p -u user --no-gui $VM 'export XDG_RUNTIME_DIR=/run/user/1000; systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber; sleep 0.5; pgrep -a "pipewire|wireplumber" || echo "   qube PipeWire stopped"'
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

rec_start(){ # $1 pacat log tag, $2 seconds: an application in the qube records through the qube's own agent
  qvm-run -q -u user --no-gui $VM "( export XDG_RUNTIME_DIR=/run/user/1000; rm -f /tmp/recmark.log; nohup sh -c 'timeout $2 parecord --raw --format=s16le --rate=44100 --channels=2 --latency-msec=20 | python3 /tmp/recmark.py > /tmp/recmark.log 2>&1' >/dev/null 2>&1 & )"
  sleep 3
  echo "   in the qube: $(qvm-run -p -u user --no-gui $VM 'pgrep -x parecord >/dev/null && echo "parecord is running" || echo "parecord is NOT running"'); pacat log: $(grep -c 'Recording start' $LG/pacat-$1.log) 'Recording start' line(s)"
}
rec_end(){ # $1 tag; sets OUT to the detector's output
  OUT=$(qvm-run -p -u user --no-gui $VM 'pkill -x parecord; sleep 1; cat /tmp/recmark.log')
  echo "$OUT" > $LG/rec-$1.log
  echo "$OUT" | grep -v "^T " | sed 's/^/     /'
}
field(){ echo "$OUT" | awk -v m=$1 -v k=$2 '$1=="COUNT" && $2==m {for(i=3;i<=NF;i++){split($i,a,"="); if(a[1]==k) print a[2]}}'; }

agent_detach_case(){ # $1 tag
  echo "-- $1: the qube's own PipeWire agent, parecord records in the qube; pipewire in the qube is stopped (SIGSTOP) for 20 s and the microphone is detached 12 s into the stop"
  guest_audio stop; guest_audio start; sleep 3; kill_pacat; start_pacat $1; sleep 2
  qvm-device mic attach $VM dom0:mic
  rec_start $1 90
  inj 0x11 1
  sleep 1; qvm-run -q -u user --no-gui $VM 'pkill -STOP -x pipewire'; TS=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) SIGSTOP to the qube's pipewire"
  sleep 12; qdb_poll 2000 $1
  qvm-device mic detach $VM dom0:mic; DT=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) mic detached (qvm-device returned), $(ms $DT $TS) ms after the SIGSTOP"
  inj 0x5a 3
  sleep 5; qvm-run -q -u user --no-gui $VM 'pkill -CONT -x pipewire'; TC=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) SIGCONT, $(ms $TC $DT) ms after the detach"
  sleep 40; kill $QP 2>/dev/null
  echo "   /audio-input/$VM after the detach: $(qdb_zero $1 $DT) (values seen: $(awk '{print $2}' $LG/qdb-$1.log | uniq | tr '\n' ' '); polled until detach+$(ms $(tail -n 1 $LG/qdb-$1.log | cut -d' ' -f1) $DT) ms)"
  echo "   in the qube (parecord output):"; rec_end $1
  N=$(field 0x5a n); LAST=$(field 0x5a last)
  echo "   audio played in dom0 after the detach (0x5a) that reached the application in the qube: ${N:-0} bytes$( [ -n "$LAST" ] && [ "${N:-0}" -gt 0 ] && echo ", the last of it $(ms $LAST $DT) ms after the detach (qube clock)")"
  echo "   pacat alive: $(kill -0 $PP 2>/dev/null && echo yes || echo no); pacat log:"; grep -E "audio-input|terminated|Recording" $LG/pacat-$1.log | tail -6 | sed 's/^/     /'
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat; guest_audio stop
}

agent_delay_case(){ # $1 tag
  echo "-- $1: the qube's own PipeWire agent, parecord records in the qube; pipewire in the qube is stopped for 30 s, no detach; delay of a marker played 8 s after it continues"
  guest_audio stop; guest_audio start; sleep 3; kill_pacat; start_pacat $1; sleep 2
  qvm-device mic attach $VM dom0:mic
  rec_start $1 115
  TA=$(date +%s.%N | cut -c1-14); inj 0x11 1
  sleep 1; qvm-run -q -u user --no-gui $VM 'pkill -STOP -x pipewire'; echo "   $(date +%T.%N | cut -c1-12) SIGSTOP to the qube's pipewire"
  sleep 30; qvm-run -q -u user --no-gui $VM 'pkill -CONT -x pipewire'; TC=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) SIGCONT"
  sleep 8; TB=$(date +%s.%N | cut -c1-14); inj 0x5a 1
  sleep 50
  echo "   in the qube (parecord output):"; rec_end $1
  A=$(field 0x11 first); B=$(field 0x5a first)
  if [ -n "$A" ] && [ -n "$B" ]; then
    echo "   marker played before the stop: first seen in the qube $(ms $A $TA) ms after dom0 started the player (this includes the clock difference between dom0 and the qube)"
    echo "   marker played 8 s after the stop ended: first seen $(ms $B $TB) ms after; delay added by the stop: $(( $(ms $B $TB) - $(ms $A $TA) )) ms"
  else
    echo "   marker not seen in the qube: before=[$A] after=[$B]"
  fi
  echo "   pacat alive: $(kill -0 $PP 2>/dev/null && echo yes || echo no); RSS $(ps -o rss= -p $PP | tr -d ' ') kB"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat; guest_audio stop
}

for b in rcmain:rcmain:both rc198:rc198:both rcmain:rcmain-again:detach; do
  inst=${b%%:*}; rest=${b#*:}; tag=${rest%%:*}; what=${rest#*:}
  echo; echo "######## $tag ($(cat $R/rpms/$inst/BUILT))"
  sl "SWAP $inst ($tag)"; echo "-- install $inst"; pset $R/rpms/$inst
  agent_detach_case $tag-agent-detach
  [ $what = both ] && agent_delay_case $tag-agent-delay
done
