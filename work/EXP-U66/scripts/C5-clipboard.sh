#!/bin/bash
set -u
L=/root/e2e/exp-u66
cd "$L" || exit 1
exec > "$L/C5-clipboard.log" 2>&1
say() { echo; echo "### $*"; }
run() { echo "\$ $*"; "$@" </dev/null 2>&1; echo "[rc=$?]"; }
XENV="DISPLAY=:0 XAUTHORITY=/run/lightdm/root/:0"
UENV="DISPLAY=:0 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus XDG_RUNTIME_DIR=/run/user/1000"
LIN=e2e-exp-u66-fw
OB=e2e-exp-u66-obsd

say "1. Record screensaver state and unlock/deactivate screensaver for clipboard test"
run hostname
run cat /proc/sys/kernel/random/boot_id
run date -u
su - user -c "env $UENV xfce4-screensaver-command -q" </dev/null 2>&1 || true
loginctl unlock-sessions 2>&1 || true
su - user -c "env $UENV xfce4-screensaver-command -d" </dev/null 2>&1 || true
sleep 1
su - user -c "env $UENV xfce4-screensaver-command -q" </dev/null 2>&1 || true
env $XENV xset dpms force on 2>&1 || true
env $XENV xset s reset 2>&1 || true

# Check keyboard grab is now free
python3 - << 'PY'
import os
os.environ["DISPLAY"] = ":0"; os.environ["XAUTHORITY"] = "/run/lightdm/root/:0"
from Xlib import display, X
d = display.Display(":0")
s = d.screen().root.grab_keyboard(True, X.GrabModeAsync, X.GrabModeAsync, X.CurrentTime)
print("grab_keyboard_after_unlock (0=free):", s)
if s == 0: d.ungrab_keyboard(X.CurrentTime)
d.sync()
PY

cat > /tmp/xtest_key.py << 'PY'
import sys, time
from Xlib import X, display, XK
from Xlib.ext import xtest

d = display.Display(":0")
kc_ctrl = d.keysym_to_keycode(XK.XK_Control_L)
kc_shift = d.keysym_to_keycode(XK.XK_Shift_L)
ch = sys.argv[1].lower()
kc_ch = d.keysym_to_keycode(XK.string_to_keysym(ch))
print(f"Sending XTest Ctrl+Shift+{ch.upper()} keycodes=({kc_ctrl},{kc_shift},{kc_ch})")
xtest.fake_input(d, X.KeyPress, kc_ctrl); d.sync(); time.sleep(0.05)
xtest.fake_input(d, X.KeyPress, kc_shift); d.sync(); time.sleep(0.05)
xtest.fake_input(d, X.KeyPress, kc_ch); d.sync(); time.sleep(0.05)
xtest.fake_input(d, X.KeyRelease, kc_ch); d.sync(); time.sleep(0.05)
xtest.fake_input(d, X.KeyRelease, kc_shift); d.sync(); time.sleep(0.05)
xtest.fake_input(d, X.KeyRelease, kc_ctrl); d.sync()
PY

send_clip_key() {
    local wid=$1 key=$2
    env $XENV xdotool windowraise "$wid" windowfocus --sync "$wid" windowactivate --sync "$wid" 2>&1 || true
    env $XENV xdotool mousemove --window "$wid" 50 50 click 1 2>&1 || true
    sleep 0.5
    echo "  active=$(env $XENV xdotool getactivewindow 2>/dev/null) focus=$(env $XENV xdotool getwindowfocus 2>/dev/null) target=$wid"
    env $XENV python3 /tmp/xtest_key.py "$key" 2>&1
    sleep 1.5
}

rm -f /var/run/qubes/qubes-clipboard.bin*

say "2. Direction 1: OpenBSD drop 2 -> dom0 -> Linux"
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

say "3. Direction 2: Linux -> dom0 -> OpenBSD drop 2 (quiet-guest stale-timestamp test for fresh_server_time)"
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

say "4. Restore screensaver state"
rm -f /tmp/xtest_key.py /var/run/qubes/qubes-clipboard.bin*
su - user -c "env $UENV xfce4-screensaver-command -a" </dev/null 2>&1 || true
echo "C5-DONE"
