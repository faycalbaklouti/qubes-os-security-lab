#!/bin/bash
set -u
L=/root/e2e/exp-u66
cd "$L" || exit 1
exec > "$L/C3-clip-usb-listener.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
XENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0"
LIN=e2e-exp-u66-fw
OB=e2e-exp-u66-obsd

say "1. Check screensaver, guid.conf, and /tmp/nc8001.log"
cat /tmp/nc8001.log 2>&1 || true
grep -v '^\s*#' /etc/qubes/guid.conf 2>/dev/null | grep -v '^\s*$' || true
su - user -c 'DISPLAY=:0 xfce4-screensaver-command -q' </dev/null 2>&1 || true
su - user -c 'DISPLAY=:0 xfce4-screensaver-command -d' </dev/null 2>&1 || true
env $XENV xset q 2>&1 | grep -E "DPMS|timeout|Monitor" || true
env $XENV xset s reset 2>&1 || true

say "2. Inbound user listener probe (:8001) on OpenBSD drop 2"
OB_IP=$(qvm-prefs $OB ip)
# On OpenBSD, start python3 TCP listener as user on 0.0.0.0:8001 (deterministic, no nc syntax/EOF ambiguity)
qvm-run -p -u user $OB '/usr/local/bin/python3 -c "import socket; s=socket.socket(); s.setsockopt(socket.SOL_SOCKET,socket.SO_REUSEADDR,1); s.bind((\"0.0.0.0\",8001)); s.listen(1); s.settimeout(12); c,a=s.accept(); c.sendall(b\"OBSD-DROP2-USER-LISTENER-OK\n\"); c.close(); s.close(); print(\"ACCEPTED\", a)"' </dev/null >/tmp/py8001.log 2>&1 &
P8001=$!
sleep 2
run qvm-run -p -u root $LIN "python3 -c 'import socket; s=socket.create_connection((\"$OB_IP\", 8001), 3); print(\"CONNECTED :8001 ->\", s.recv(64)); s.close()'"
wait $P8001 2>/dev/null || true
cat /tmp/py8001.log 2>&1 || true

say "3. Read real data block from attached virtual USB mass-storage disk (/dev/rsd3c) over qvhci(4)"
run qvm-usb attach $OB "${LIN}:1-1"
sleep 4
run qvm-run -p -u root $OB '
dmesg | grep -E "umass0|sd3" | tail -n 8
dd if=/dev/rsd3c bs=512 count=1 2>/dev/null | strings -n 8 | head -n 5
'
run qvm-usb detach $OB "${LIN}:1-1"
sleep 2

say "4. Bidirectional Clipboard (OpenBSD drop 2 <-> dom0 <-> Linux) with screensaver deactivated & explicit window focus"
rm -f /var/run/qubes/qubes-clipboard.bin*

# Helper: send Ctrl+Shift+C or Ctrl+Shift+V via xdotool keydown/keyup (after raising, moving mouse, clicking inside window)
send_clip_key() {
    local wid=$1 key=$2
    env $XENV xdotool windowraise "$wid" windowfocus --sync "$wid" windowactivate --sync "$wid" 2>&1 || true
    env $XENV xdotool mousemove --window "$wid" 50 50 click 1 2>&1 || true
    sleep 0.5
    echo "  active_window=$(env $XENV xdotool getactivewindow 2>/dev/null) focus_window=$(env $XENV xdotool getwindowfocus 2>/dev/null) target=$wid"
    env $XENV xdotool keydown Control_L keydown Shift_L key "$key" keyup Shift_L keyup Control_L 2>&1 || true
    sleep 1.5
}

echo "--- 4a. OpenBSD -> dom0 -> Linux ---"
qvm-run -p -u user $OB  'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py serve "EXP-U66-OBSD-TO-LIN-12345" 35 EXP_U66_OBSD_CLIP' </dev/null >/tmp/clip_ob1.log 2>&1 &
P_OB1=$!
qvm-run -p -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py win EXP_U66_LIN_CLIP 35' </dev/null >/tmp/clip_lin1.log 2>&1 &
P_LIN1=$!
OW=""; LW=""
for i in $(seq 1 20); do
    OW=$(env $XENV xdotool search --onlyvisible --name "EXP_U66_OBSD_CLIP" 2>/dev/null | head -n 1)
    LW=$(env $XENV xdotool search --onlyvisible --name "EXP_U66_LIN_CLIP" 2>/dev/null | head -n 1)
    [ -n "$OW" ] && [ -n "$LW" ] && break
    sleep 1
done
echo "Found visible windows: OW=[$OW] LW=[$LW]"
if [ -n "$OW" ] && [ -n "$LW" ]; then
    send_clip_key "$OW" c
    echo "dom0 clipboard after Ctrl+Shift+C on OpenBSD:"
    ls -la /var/run/qubes/qubes-clipboard* 2>&1 || true
    echo "  bin=[$(cat /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo MISSING)]"
    echo "  source=[$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null || echo MISSING)]"
    echo "  metadata=[$(cat /var/run/qubes/qubes-clipboard.bin.metadata 2>/dev/null || echo MISSING)]"

    send_clip_key "$LW" v
    echo "Linux CLIPBOARD after Ctrl+Shift+V:"
    run qvm-run -p -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py get'
    echo "dom0 clipboard size after paste: $(stat -c %s /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo ABSENT)"
fi
kill $P_OB1 $P_LIN1 2>/dev/null || true
qvm-run -p -u user $OB  'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
qvm-run -p -u user $LIN 'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
echo "ob1 serve log: $(cat /tmp/clip_ob1.log)"
sleep 1

echo "--- 4b. Linux -> dom0 -> OpenBSD (quiet-guest stale-timestamp test for drop 2 fresh_server_time) ---"
run qvm-run -p -u user $OB 'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py serve "OLD-LOCAL-CLIP" 1 OLD_OWNER_WIN'
sleep 1
qvm-run -p -u user $LIN 'DISPLAY=:0 /usr/bin/python3 /tmp/obsd_clip.py serve "EXP-U66-LIN-TO-OBSD-67890" 35 EXP_U66_LIN_CLIP2' </dev/null >/tmp/clip_lin2.log 2>&1 &
P_LIN2=$!
qvm-run -p -u user $OB  'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py win EXP_U66_OBSD_CLIP2 35' </dev/null >/tmp/clip_ob2.log 2>&1 &
P_OB2=$!
OW2=""; LW2=""
for i in $(seq 1 20); do
    OW2=$(env $XENV xdotool search --onlyvisible --name "EXP_U66_OBSD_CLIP2" 2>/dev/null | head -n 1)
    LW2=$(env $XENV xdotool search --onlyvisible --name "EXP_U66_LIN_CLIP2" 2>/dev/null | head -n 1)
    [ -n "$OW2" ] && [ -n "$LW2" ] && break
    sleep 1
done
echo "Found visible windows: LW2=[$LW2] OW2=[$OW2]"
if [ -n "$OW2" ] && [ -n "$LW2" ]; then
    send_clip_key "$LW2" c
    echo "dom0 clipboard after Ctrl+Shift+C on Linux:"
    echo "  bin=[$(cat /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo MISSING)]"
    echo "  source=[$(cat /var/run/qubes/qubes-clipboard.bin.source 2>/dev/null || echo MISSING)]"

    send_clip_key "$OW2" v
    echo "OpenBSD CLIPBOARD after Ctrl+Shift+V:"
    run qvm-run -p -u user $OB 'DISPLAY=:0 /usr/local/bin/python3 /tmp/obsd_clip.py get'
    echo "dom0 clipboard size after paste: $(stat -c %s /var/run/qubes/qubes-clipboard.bin 2>/dev/null || echo ABSENT)"
fi
kill $P_OB2 $P_LIN2 2>/dev/null || true
qvm-run -p -u user $OB  'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
qvm-run -p -u user $LIN 'pkill -f obsd_clip.py 2>/dev/null || true' </dev/null >/dev/null 2>&1
echo "lin2 serve log: $(cat /tmp/clip_lin2.log)"

echo "C3-DONE"
