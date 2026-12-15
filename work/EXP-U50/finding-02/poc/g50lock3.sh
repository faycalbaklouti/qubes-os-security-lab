#!/bin/bash
set -u
B=/root/e2e/EXP-U50/gui; GUI=e2e-exp-u50-gui
UENV="runuser -u user -- env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
G() { qvm-run -p -u root --no-gui $GUI "$1"; }
cap() { G "$UENV python3 /home/user/u50/shot.py /home/user/u50/shots/$1-root.png >/dev/null; python3 /home/user/u50/rfbshot.py /home/user/u50/shots/$1-vnc.png >/dev/null; cmp -s /home/user/u50/shots/$1-root.png /home/user/u50/shots/$1-vnc.png && echo '$1: root capture == VNC framebuffer' || echo '$1: root capture != VNC framebuffer'; python3 -c \"from PIL import Image, ImageStat; print('$1 mean brightness', round(sum(ImageStat.Stat(Image.open('/home/user/u50/shots/$1-vnc.png').convert('RGB')).mean)/3, 1))\"; $UENV xfce4-screensaver-command --query | head -1"; }
unlock() { G "$UENV timeout 5 xdotool key Return; sleep 2; $UENV timeout 10 xdotool type --delay 120 'u50-lock-test'; $UENV timeout 5 xdotool key Return; sleep 3; $UENV xfce4-screensaver-command --query | head -1"; }
echo "host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "== B: window manager restart while locked"
G "$UENV xfce4-screensaver-command --lock"; sleep 4
cap lock3-B1-locked
G "pgrep -x xfwm4; pkill -SEGV -x xfwm4"; sleep 4
G "pgrep -x xfwm4"
cap lock3-B2-locked-after-wm-restart
sleep 6
cap lock3-B3-locked-10s-after-wm-restart
unlock
cap lock3-B4-after-unlock
echo "== A: idle activation after 1 minute without input"
G "$UENV xfconf-query -c xfce4-screensaver -p /saver/idle-activation/delay -n -t int -s 1; $UENV xfconf-query -c xfce4-screensaver -l -v"
sleep 80
cap lock3-A1-idle-80s
sleep 20
cap lock3-A2-idle-100s
unlock
G "$UENV xfconf-query -c xfce4-screensaver -p /saver/idle-activation/delay -r; $UENV xfconf-query -c xfce4-screensaver -l -v"
for f in lock3-B1-locked lock3-B2-locked-after-wm-restart lock3-B3-locked-10s-after-wm-restart lock3-B4-after-unlock lock3-A1-idle-80s lock3-A2-idle-100s; do G "cat /home/user/u50/shots/$f-vnc.png" > $B/$f-vnc.png; done
