#!/bin/bash
set -u
L=/root/e2e/exp-u66
cd "$L" || exit 1
exec > "$L/C2-clip-audio-usb.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
XENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0"
LIN=e2e-exp-u66-fw
OB=e2e-exp-u66-obsd

say "environment"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u

say "=== 1. Inbound TCP probe for user listener (:8001) on OpenBSD drop 2 ==="
OB_IP=$(qvm-prefs $OB ip)
qvm-run -p -u user $OB 'printf "OBSD-DROP2-LISTENER-OK\n" | timeout 15 nc -l 8001' </dev/null >/tmp/nc8001.log 2>&1 &
NC_PID=$!
sleep 2
run qvm-run -p -u root $LIN "python3 -c 'import socket; s=socket.create_connection((\"$OB_IP\", 8001), 3); print(\"CONNECTED :8001 ->\", s.recv(64)); s.close()'"
wait $NC_PID 2>/dev/null || true

say "=== 2. BIDIRECTIONAL CLIPBOARD (OpenBSD drop 2 <-> dom0 <-> Linux) ==="
rm -f /var/run/qubes/qubes-clipboard.bin*

echo "--- 2a. OpenBSD -> dom0 -> Linux ---"
qvm-run -p -u user $OB  'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py serve "EXP-U66-OBSD-TO-LIN-12345" 30 EXP_U66_OBSD_CLIP' </dev/null >/tmp/clip_ob1.log 2>&1 &
P_OB1=$!
qvm-run -p -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py win EXP_U66_LIN_CLIP 30' </dev/null >/tmp/clip_lin1.log 2>&1 &
P_LIN1=$!

OW=""; LW=""
for i in $(seq 1 20); do
    OW=$(env $XENV xdotool search --name "EXP_U66_OBSD_CLIP" 2>/dev/null | head -n 1)
    LW=$(env $XENV xdotool search --name "EXP_U66_LIN_CLIP" 2>/dev/null | head -n 1)
    [ -n "$OW" ] && [ -n "$LW" ] && break
    sleep 1
done
echo "Found dom0 windows: OW=[$OW] LW=[$LW]"
if [ -n "$OW" ] && [ -n "$LW" ]; then
    env $XENV xdotool windowactivate --sync "$OW" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+c 2>&1 || true
    sleep 2
    echo "dom0 clipboard after Ctrl+Shift+C on OpenBSD:"
    echo "  bin=[$(cat /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo MISSING)]"
    echo "  source=[$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null || echo MISSING)]"
    echo "  metadata=[$(cat /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null || echo MISSING)]"

    env $XENV xdotool windowactivate --sync "$LW" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+v 2>&1 || true
    sleep 2
    echo "Linux CLIPBOARD after Ctrl+Shift+V:"
    run qvm-run -p -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py get'
    echo "dom0 clipboard size after paste: $(stat -c %s /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo ABSENT)"
else
    echo "ERROR: windows not found; ob1=[$(cat /tmp/clip_ob1.log)] lin1=[$(cat /tmp/clip_lin1.log)]"
fi
kill $P_OB1 $P_LIN1 2>/dev/null || true
qvm-run -p -u user $OB  'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
qvm-run -p -u user $LIN 'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
echo "ob1 serve log: $(cat /tmp/clip_ob1.log)"
sleep 1

echo "--- 2b. Linux -> dom0 -> OpenBSD (with stale-timestamp local owner exit first!) ---"
run qvm-run -p -u user $OB 'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py serve "OLD-LOCAL-CLIP" 1 OLD_OWNER_WIN'
sleep 1
qvm-run -p -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py serve "EXP-U66-LIN-TO-OBSD-67890" 30 EXP_U66_LIN_CLIP2' </dev/null >/tmp/clip_lin2.log 2>&1 &
P_LIN2=$!
qvm-run -p -u user $OB  'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py win EXP_U66_OBSD_CLIP2 30' </dev/null >/tmp/clip_ob2.log 2>&1 &
P_OB2=$!

OW2=""; LW2=""
for i in $(seq 1 20); do
    OW2=$(env $XENV xdotool search --name "EXP_U66_OBSD_CLIP2" 2>/dev/null | head -n 1)
    LW2=$(env $XENV xdotool search --name "EXP_U66_LIN_CLIP2" 2>/dev/null | head -n 1)
    [ -n "$OW2" ] && [ -n "$LW2" ] && break
    sleep 1
done
echo "Found dom0 windows: LW2=[$LW2] OW2=[$OW2]"
if [ -n "$OW2" ] && [ -n "$LW2" ]; then
    env $XENV xdotool windowactivate --sync "$LW2" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+c 2>&1 || true
    sleep 2
    echo "dom0 clipboard after Ctrl+Shift+C on Linux:"
    echo "  bin=[$(cat /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo MISSING)]"
    echo "  source=[$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null || echo MISSING)]"

    env $XENV xdotool windowactivate --sync "$OW2" 2>&1 || true
    sleep 1
    env $XENV xdotool key --clearmodifiers ctrl+shift+v 2>&1 || true
    sleep 2
    echo "OpenBSD CLIPBOARD after Ctrl+Shift+V:"
    run qvm-run -p -u user $OB 'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py get'
    echo "dom0 clipboard size after paste: $(stat -c %s /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo ABSENT)"
else
    echo "ERROR: windows not found; lin2=[$(cat /tmp/clip_lin2.log)] ob2=[$(cat /tmp/clip_ob2.log)]"
fi
kill $P_OB2 $P_LIN2 2>/dev/null || true
qvm-run -p -u user $OB  'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
qvm-run -p -u user $LIN 'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
echo "lin2 serve log: $(cat /tmp/clip_lin2.log)"

say "=== 3. AUDIO PLAYBACK (440 Hz tone -> dom0 PipeWire) & CAPTURE ISOLATION ==="
run qvm-run -p -u user $OB '/usr/local/bin/python3 -c "import math,struct,wave; r=44100; n=int(r*2.5); w=wave.open(\"/tmp/tone440.wav\",\"wb\"); w.setnchannels(2); w.setsampwidth(2); w.setframerate(r); f=bytearray(); [f.extend(struct.pack(\"<hh\",int(16000*math.sin(2*math.pi*440*i/r)),int(16000*math.sin(2*math.pi*440*i/r)))) for i in range(n)]; w.writeframes(f); w.close(); print(\"wrote_bytes=\", len(f))"'

echo "--- Baseline dom0 Dummy Output monitor (before playback) ---"
su - user -c 'XDG_RUNTIME_DIR=/run/user/1000 python3 /tmp/exp-u66-dom0-rec.py 1.0 auto_null.monitor' </dev/null 2>&1

echo "--- Play 440 Hz tone from OpenBSD via aucat while recording dom0 Dummy Output monitor ---"
qvm-run -p -u user $OB 'aucat -i /tmp/tone440.wav' </dev/null >/tmp/aucat_play.log 2>&1 &
PLAY_PID=$!
sleep 0.3
su - user -c 'XDG_RUNTIME_DIR=/run/user/1000 python3 /tmp/exp-u66-dom0-rec.py 2.5 auto_null.monitor' </dev/null 2>&1
wait $PLAY_PID; echo "aucat_play_rc=$? log=[$(cat /tmp/aucat_play.log)]"

echo "--- Analyze captured /tmp/rec.wav (mic NOT attached -> must be pure silence) ---"
run qvm-run -p -u user $OB '/usr/local/bin/python3 -c "import struct,wave; w=wave.open(\"/tmp/rec.wav\",\"rb\"); n=w.getnframes(); raw=w.readframes(n); v=struct.unpack(f\"<{len(raw)//2}h\",raw); print(f\"CAPTURED frames={n} ch={w.getnchannels()} sr={w.getframerate()} peak={max(abs(x) for x in v)} nonzero={sum(1 for x in v if x!=0)}\")"'

say "=== 4. LIVE USB ATTACH, READ, & DETACH via qvhci(4) ==="
run qvm-usb list
DEV=$(qvm-usb list --raw-data 2>/dev/null | awk -F'|' -v q="$LIN" '$1 ~ ("^" q ":") {print $1; exit}')
[ -n "$DEV" ] || DEV=$(qvm-usb list 2>/dev/null | awk -v q="$LIN" '$1 ~ ("^" q ":") {print $1; exit}')
echo "Virtual USB device: [$DEV]"

echo "--- OpenBSD state BEFORE USB attach ---"
run qvm-run -p -u root $OB 'sysctl hw.disknames; usbdevs -v 2>&1; ls -la /dev/qvhci 2>&1'

echo "--- qvm-usb attach $OB $DEV ---"
run qvm-usb attach $OB "$DEV"
sleep 4
run qvm-usb list

echo "--- OpenBSD state AFTER USB attach ---"
run qvm-run -p -u root $OB 'ls -la /dev/qvhci /var/run/qubes/usb-import-* 2>&1; ps ax -o pid,user,comm,args | grep qvhci | grep -v grep; usbdevs -v 2>&1; sysctl hw.disknames; dmesg | tail -n 25'

echo "--- Read marker block from attached virtual USB mass-storage disk inside OpenBSD ---"
run qvm-run -p -u root $OB 'NEWDISK=$(sysctl -n hw.disknames | tr "," "\n" | awk -F: "/^sd[2-9]:/ {print \$1; exit}"); echo "NEWDISK=[$NEWDISK]"; [ -n "$NEWDISK" ] && dd if="/dev/r${NEWDISK}c" bs=512 count=1 2>/dev/null | strings -n 8 | head -n 5'

echo "--- qvm-usb detach $OB $DEV ---"
run qvm-usb detach $OB "$DEV"
sleep 3
run qvm-usb list
echo "--- OpenBSD state AFTER USB detach ---"
run qvm-run -p -u root $OB 'ps ax -o pid,user,comm,args | grep qvhci | grep -v grep || echo "qvhci-import exited cleanly"; ls -la /var/run/qubes/usb-import-* 2>&1 || true; dmesg | tail -n 15; sysctl hw.disknames'

echo "C2-DONE"
