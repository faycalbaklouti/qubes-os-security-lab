#!/bin/bash
UENV="env DISPLAY=:0 XAUTHORITY=/run/lightdm/user/xauthority XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus"
H=$(openssl passwd -6 "$1")
usermod -p "$H" user && echo "user password set for the lock-screen test"
runuser -u user -- $UENV xrandr -s 1024x768
runuser -u user -- $UENV xrandr -q | head -3
pkill -u user -f qvm-start-daemon
mkdir -p /home/user/u50 && chown user:user /home/user/u50
setsid -f runuser -u user -- $UENV qvm-start-daemon --all --watch > /home/user/u50/qvm-start-daemon.log 2>&1 < /dev/null
sleep 3
pgrep -a -f qvm-start-daemon
