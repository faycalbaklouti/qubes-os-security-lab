#!/bin/bash
# EXP-U34 regression run of qubes-gui-daemon#198 and #200 on the R4.4 development lab with the installed
# pacat-simple-vchan (qubes-audio-daemon, main here), adapted from the L2 t198.sh/t198e.sh: l2pa_guest speaks the
# audio vchan protocol in a throwaway qube whose PipeWire agent is stopped (standing in for a compromised qube).
# #198: mic detached while the qube reads slowly or not at all; how long /audio-input/<qube> stays 1.
# #200: CORK/UNCORK after the playback vchan is closed (post-drain), and a flood of 500000 UNCORK commands.
# Needs the lab user logged in (PipeWire in the user session; painject.py plays into its default sink).
K=/root/completion-20261212/EXP-U34/198; LG=$K/logs; mkdir -p $LG
exec > >(tee $K/t198-r44.log) 2>&1
VM=e2e-u34-aud
echo "== $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) (nested lab u34, KSM on at L0)"
rpm -q qubes-audio-daemon qubes-gui-daemon pipewire pipewire-pulseaudio pulseaudio-libs; sha256sum /usr/bin/pacat-simple-vchan
qvm-check -q $VM 2>/dev/null || qvm-create -q -t fedora-44-xfce -l red --prop netvm= --prop memory=600 --prop maxmem=600 --prop audiovm=dom0 $VM
qvm-start --skip-if-running $VM; D=$(qvm-prefs $VM xid); echo "qube $VM domid=$D audiovm=$(qvm-prefs $VM audiovm)"
mkdir -p /var/tmp/e2e-u34; install -m 0644 $K/painject.py /var/tmp/e2e-u34/painject.py; sha256sum $K/l2pa_guest /var/tmp/e2e-u34/painject.py
qvm-run -p -u root --no-gui $VM 'cat > /tmp/l2pa_guest && chmod 0755 /tmp/l2pa_guest' < $K/l2pa_guest
qvm-run -p -u user --no-gui $VM 'XDG_RUNTIME_DIR=/run/user/1000 systemctl --user mask --runtime --now pipewire.socket pipewire-pulse.socket pipewire.service pipewire-pulse.service wireplumber.service >/dev/null 2>&1; pkill -9 -x pipewire; pkill -9 -x pipewire-pulse; pkill -9 -x wireplumber; sleep 0.5; pgrep -a "pipewire|wireplumber" || echo GUEST_AUDIO_STOPPED'
inj(){ runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 python3 /var/tmp/e2e-u34/painject.py $1 $2; }
kill_pacat(){ pkill -f "pacat-simple-vchan -l $D " ; sleep 1; pgrep -f "pacat-simple-vchan -l $D " >/dev/null && { pkill -9 -f "pacat-simple-vchan -l $D "; sleep 1; }; }
start_pacat(){ # $1 tag ; the guest must already listen
  runuser -u user -- env XDG_RUNTIME_DIR=/run/user/1000 /usr/bin/pacat-simple-vchan -l $D $VM > $LG/pacat-$1.log 2>&1 &
  sleep 2; PP=$(pgrep -u user -f "^/usr/bin/pacat-simple-vchan -l $D " | head -1)
  echo "   pacat pid $PP rss_kB=$(ps -o rss= -p $PP)"
}
pkill -u user -f "pacat-simple-vchan.* $VM\$" ; kill_pacat
mic_case(){ # $1 tag, $2 guest args "<slow s> <fast s> <bytes per 100 ms>"
  echo "-- mic case $1: guest mic $2"
  qvm-device mic detach $VM dom0:mic >/dev/null 2>&1; kill_pacat
  qvm-run -p --no-gui $VM "/tmp/l2pa_guest mic $2" > $LG/198-guest-$1.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 198-$1
  ( for i in $(seq 1 600); do echo "$(date +%s.%N | cut -c1-14) $(qubesdb-read /audio-input/$VM 2>/dev/null)"; sleep 0.02; done ) > $LG/198-qdb-$1.log & QP=$!
  qvm-device mic attach $VM dom0:mic; echo "   $(date +%T.%N | cut -c1-12) mic attached: $(qvm-device mic ls | grep $VM | tr -s ' ')"
  sleep 0.5; inj 0x11 3 | sed 's/^/   /'
  qvm-device mic detach $VM dom0:mic; DT=$(date +%s.%N | cut -c1-14); echo "   $(date +%T.%N | cut -c1-12) mic detached; qvm-device mic ls shows $(qvm-device mic ls | grep -c $VM) attachment"
  sleep 2; echo "   $(date +%T.%N | cut -c1-12) injecting 0x5A for 5 s (all of it after the detach)"; inj 0x5a 5 | sed 's/^/   /'
  wait $GP; kill $QP 2>/dev/null
  echo "   guest:"; grep -E "CONNECTED|SENT|RESULT" $LG/198-guest-$1.log | sed 's/^/     /'
  F=$(awk -v d=$DT '$1>=d && $2=="0"{print $1; exit}' $LG/198-qdb-$1.log)
  echo "   /audio-input/$VM values seen: $(awk '{print $2}' $LG/198-qdb-$1.log | uniq | tr '\n' ' '); went to 0 at $( [ -n "$F" ] && awk -v f=$F -v d=$DT 'BEGIN{printf "detach+%d ms", (f-d)*1000}' || echo never)"
  echo "   pacat log:"; grep -vE '^\s*$' $LG/pacat-198-$1.log | grep -vE 'Delay|^[0-9]+ usec' | head -12 | sed 's/^/     /'
  kill_pacat
}
postdrain_case(){
  echo "-- post-drain case: close the playback vchan, then CORK/UNCORK"; kill_pacat
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest postdrain' > $LG/200-pd-guest.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 200pd
  wait $GP; sleep 2; for i in $(seq 1 20); do kill -0 $PP 2>/dev/null || break; sleep 1; done
  wait $PP 2>/dev/null; echo "   pacat running after the guest ended: $(kill -0 $PP 2>/dev/null && echo yes || echo no)"
  echo "   guest: $(grep -E 'CLOSED|SENT|closed' $LG/200-pd-guest.log | tr '\n' ' ')"
  echo "   pacat log tail:"; tail -n 5 $LG/pacat-200pd.log | sed 's/^/     /'
  coredumpctl list --no-pager --since "-3min" 2>/dev/null | grep pacat | sed 's/^/   coredump: /'
  kill_pacat
}
flood_case(){
  echo "-- flood case: 500000 UNCORK commands"; kill_pacat
  qvm-run -p --no-gui $VM '/tmp/l2pa_guest flood 500000' > $LG/200-flood-guest.log 2>&1 &
  GP=$!; sleep 1.5; start_pacat 200f; R0=$(ps -o rss= -p $PP); MAX=$R0; T0=$(date +%s)
  while kill -0 $PP 2>/dev/null; do r=$(ps -o rss= -p $PP 2>/dev/null); [ -n "$r" ] && [ $r -gt $MAX ] && MAX=$r; sleep 0.2; kill -0 $GP 2>/dev/null || break; done
  wait $GP
  echo "   guest: $(grep SENT $LG/200-flood-guest.log); consumed in about $(( $(date +%s) - T0 )) s"
  echo "   pacat RSS at start ${R0} kB, peak ${MAX} kB; log lines $(wc -l < $LG/pacat-200f.log); 'Stream uncork' lines $(grep -c 'Stream uncork' $LG/pacat-200f.log)"
  kill_pacat
}
echo; echo "######## installed build (R4.4 stock)"
mic_case slow "14 8 64"
mic_case stalled "14 8 0"
postdrain_case
flood_case
qvm-device mic detach $VM dom0:mic >/dev/null 2>&1
qvm-kill $VM >/dev/null 2>&1; sleep 3; qvm-remove -f $VM >/dev/null 2>&1
echo "== done $(date -u +%FT%TZ); qube removed: $(qvm-check $VM >/dev/null 2>&1 && echo no || echo yes)"
