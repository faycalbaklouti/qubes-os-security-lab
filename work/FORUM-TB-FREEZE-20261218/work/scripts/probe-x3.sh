#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
while pgrep -f '[b]atch.sh' >/dev/null; do sleep 2; done
Q='export DISPLAY=:0; echo "uptime=$(cut -d" " -f1 /proc/uptime)"; xrandr --listmonitors | head -2; xdpyinfo | grep dimensions; xrandr --verbose | grep -E "WIDTH_MM|HEIGHT_MM" | head -2'
qvm-run -q --no-gui --dispvm=e2e-tbf-dvm-nl -- 'sleep 200' &
H=$!
for i in $(seq 60); do D=$(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dvm-nl" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u root --pass-io --no-gui --no-autostart $D true 2>/dev/null && break; sleep 1; done
sleep 8; echo "=== before"; qvm-run -u user -p --no-gui --no-autostart $D "$Q"
printf '%s\n' '1920 1200 0 0 508 317' | qvm-run -q -p --service --no-autostart $D qubes.SetMonitorLayout; sleep 3
echo "=== after proper call with mm"; qvm-run -u user -p --no-gui --no-autostart $D "$Q"
qvm-kill $D; kill $H 2>/dev/null; wait
