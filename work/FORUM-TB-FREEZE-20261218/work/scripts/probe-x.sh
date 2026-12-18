#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
qvm-run -q --no-gui --dispvm=e2e-tbf-dbg-dvm-nl -- 'sleep 200' &
H=$!
for i in $(seq 60); do D=$(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dbg-dvm-nl" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u root --pass-io --no-gui --no-autostart $D true 2>/dev/null && break; sleep 1; done
echo "disp=$D"
sleep 8
qvm-run -u user -p --no-gui --no-autostart $D 'bash -s' <<'EOF'
export DISPLAY=:0
for i in $(seq 40); do xrandr -q >/dev/null 2>&1 && break; sleep 0.5; done
echo "uptime=$(cut -d' ' -f1 /proc/uptime) before any layout call:"; xrandr --listmonitors; xdpyinfo | grep dimensions; xrandr -q | head -3
echo "--- xprobe:"; pgrep -af xprobe | head -3; cat /tmp/tbf-xprobe.log 2>&1 | head -5

EOF
echo "=== sending one layout call"
printf '%s\n' '1920 1200 0 0 508 317' | qvm-run -q --service --no-autostart $D qubes.SetMonitorLayout
sleep 3
qvm-run -u user -p --no-gui --no-autostart $D 'export DISPLAY=:0; echo "uptime=$(cut -d" " -f1 /proc/uptime) after:"; xrandr --listmonitors; xdpyinfo | grep dimensions; cat /tmp/tbf-xprobe.log'
qvm-kill $D; kill $H 2>/dev/null; wait
