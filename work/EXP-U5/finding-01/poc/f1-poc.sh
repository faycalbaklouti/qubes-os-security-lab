#!/bin/bash
# EXP-U5 finding-01 PoC: microphone stays live after a netvm change removes
# /audio-input-config/<qube>, while dom0 reports the microphone as not attached.
# Runs in dom0 on throwaway qubes e2e-u5-mic / e2e-u5-net only. No dom0 files are changed.
set -u
L=/root/e2e/exp-u5; cd $L
MIC=e2e-u5-mic; NET=e2e-u5-net
PACAT=${PACAT:-/usr/bin/pacat-simple-vchan}
LABEL=${LABEL:-stock}
RUN="sudo -u user env XDG_RUNTIME_DIR=/run/user/1000"
say(){ echo; echo "### $*"; }
state(){
  echo "\$ qvm-device mic list"; qvm-device mic list
  for k in audio-input-config audio-input audio-input-request; do
    printf '$ qubesdb-read -d dom0 /%s/%s -> ' $k $MIC; qubesdb-read -d dom0 /$k/$MIC 2>&1
  done
}
rec(){ qvm-run -q --pass-io --no-gui $MIC "python3 /tmp/rec.py 5 $1"; }
say "host / versions ($LABEL)"; hostname; cat /proc/sys/kernel/random/boot_id; date -u
rpm -q qubes-core-dom0 qubes-gui-daemon qubes-audio-daemon qubes-gui-dom0 pipewire-pulseaudio
sha256sum $PACAT /usr/lib/python3.13/site-packages/qubesguidaemon/mic.py
echo "KSM run: $(cat /sys/kernel/mm/ksm/run)"
for vm in $MIC $NET; do
  qvm-check -q $vm 2>/dev/null || qvm-create --class AppVM --template fedora-44-xfce --label red $vm
  qvm-prefs $vm memory 600; qvm-prefs $vm maxmem 0
done
qvm-prefs $NET netvm ''; qvm-prefs $NET provides_network True
# clean start of the mic qube with no netvm
qvm-check -q --running $MIC && qvm-shutdown --wait $MIC
pkill -f "pacat-simple-vchan.* $MIC\$"; sleep 1
qvm-prefs $MIC netvm ''
qvm-start --skip-if-running $NET; qvm-start $MIC
XID=$(qvm-prefs $MIC xid); echo "$MIC xid $XID, netvm '$(qvm-prefs $MIC netvm)'"
qvm-run -q --pass-io --no-gui $MIC 'cat > /tmp/rec.py' < $L/rec.py
# keep one login session open in the qube for the whole run, as a desktop session would
# (without it systemd stops the user's PipeWire 10 s after each qvm-run and the daemon reconnects)
qvm-run -q --no-gui $MIC 'sleep 900' &
HOLD=$!
say "start the audio daemon for the qube (same command line as qvm-start-daemon)"
echo "\$ $PACAT -l $XID $MIC"
$RUN $PACAT -l $XID $MIC > $L/pacat-$LABEL.log 2>&1 &
sleep 6; pgrep -af "pacat-simple-vchan.* $MIC\$"
say "room-audio stand-in: 440 Hz tone played in dom0 (default source is the monitor of dom0's output)"
$RUN speaker-test -t sine -f 440 -c 2 -r 44100 -l 0 > /dev/null 2>&1 &
sleep 2
say "1. microphone NOT attached: qube records"
state; rec not-attached
say "2. user attaches the microphone: qube records"
echo "\$ qvm-device mic attach $MIC dom0:mic"; qvm-device mic attach $MIC dom0:mic; sleep 2
state; rec attached
say "3. user changes the qube's netvm while it runs (no microphone action)"
echo "\$ qvm-prefs $MIC netvm $NET"; qvm-prefs $MIC netvm $NET; sleep 3
state
echo "dom0 PipeWire record streams:"; $RUN wpctl status | sed -n '/Streams:/,/^Video/p' | grep -E "e2e-u5|input_F" 
rec after-netvm-change
say "4. user tries to detach in dom0"
echo "\$ qvm-device mic detach $MIC dom0:mic"; qvm-device mic detach $MIC dom0:mic; echo "exit code $?"; sleep 2
state; rec after-detach-attempt
say "5. ${WAIT:-60} s later, still recording?"
sleep ${WAIT:-60}; rec later
say "audio daemon log (QubesDB / mic lines)"
grep -n -E "mic allowed|audio-input|Recording|no /audio|QubesDB" $L/pacat-$LABEL.log | tail -20
say "6. control: restart the qube's audio daemon, attach, detach normally (no netvm change)"
pkill -f "pacat-simple-vchan.* $MIC\$"; sleep 2
$RUN $PACAT -l $XID $MIC > $L/pacat-$LABEL-control.log 2>&1 &
sleep 6
qvm-device mic attach $MIC dom0:mic; sleep 2; rec control-attached
qvm-device mic detach $MIC dom0:mic; echo "detach exit code $?"; sleep 2; state; rec control-detached
say "7. regression check: an entry left by a killed qube is cleared at its next start"
qvm-device mic attach $MIC dom0:mic; sleep 2
kill $HOLD 2>/dev/null; pkill -f "pacat-simple-vchan.* $MIC\$"
echo "\$ qvm-kill $MIC"; qvm-kill $MIC; sleep 3
printf 'after kill:  /audio-input-config/%s -> ' $MIC; qubesdb-read -d dom0 /audio-input-config/$MIC 2>&1
echo "\$ qvm-start $MIC"; qvm-start $MIC
printf 'after start: /audio-input-config/%s -> ' $MIC; qubesdb-read -d dom0 /audio-input-config/$MIC 2>&1
qvm-device mic list
XID=$(qvm-prefs $MIC xid)
qvm-run -q --pass-io --no-gui $MIC 'cat > /tmp/rec.py' < $L/rec.py
$RUN $PACAT -l $XID $MIC > $L/pacat-$LABEL-restart.log 2>&1 &
sleep 6; rec after-restart
grep -E "mic allowed|no /audio|not allowed" $L/pacat-$LABEL-restart.log | head -3
say "cleanup"
pkill -u user -x speaker-test
qvm-prefs $MIC netvm ''
pkill -f "pacat-simple-vchan.* $MIC\$"
qvm-shutdown --wait $MIC
state
date -u
