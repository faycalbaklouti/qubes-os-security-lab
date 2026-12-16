#!/bin/bash
# run 1 (runs on the lab host): make sure the u32 lab runs (cold boot with an empty SD slot if QEMU is off), wait for dom0,
# log in at the greeter and switch the screen saver off so screen dumps show the desktop.  Usage: labup.sh
set -u
B=/lab
if ! kill -0 "$(cat $B/vm/qemu.pid 2>/dev/null)" 2>/dev/null; then
  echo "LABUP cold boot $(date -u +%FT%TZ)"
  systemd-run --user --scope --quiet --unit="u32-qemu-$(date +%s)" env LAB_SMP=4 LAB_MEM=10240 $B/bin/boot-u32.sh || exit 1
fi
for i in $(seq 1 60); do timeout 20 $B/bin/d0.sh true >/dev/null 2>&1 && break; sleep 10; done
timeout 60 $B/bin/d0.sh 'echo "dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) uptime=$(cut -d" " -f1 /proc/uptime)"' || exit 1
if ! timeout 60 $B/bin/d0.sh 'loginctl list-sessions --no-legend | awk '\''$3=="user" && $4=="seat0"'\'' | grep -q .'; then
  sleep 45
  /lab/scripts/qmp.py u32 type "qubeslab\n"
  sleep 30
fi
timeout 120 $B/bin/d0.sh 'U=user; UID_=$(id -u $U); E="env DISPLAY=:0 XAUTHORITY=/home/$U/.Xauthority DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/$UID_/bus"; runuser -u $U -- $E xset s off -dpms s noblank 2>/dev/null; runuser -u $U -- $E xfconf-query -c xfce4-screensaver -p /saver/enabled -n -t bool -s false 2>/dev/null; runuser -u $U -- $E xfconf-query -c xfce4-screensaver -p /lock/enabled -n -t bool -s false 2>/dev/null; loginctl list-sessions --no-legend | awk '\''$3=="user" && $4=="seat0"'\'' | grep . || echo "(no user session on seat0)"'
echo "LABUP_DONE $(date -u +%FT%TZ)"
