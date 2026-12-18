#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
Q='export DISPLAY=:0; echo "uptime=$(cut -d" " -f1 /proc/uptime) user=$(id -un)"; xrandr --listmonitors | head -2; xdpyinfo | grep dimensions'
qvm-run -q --no-gui --dispvm=e2e-tbf-dvm -- 'sleep 200' &
H=$!
for i in $(seq 60); do D=$(qvm-ls --raw-data --fields name,class,template | awk -F'|' '$2=="DispVM" && $3=="e2e-tbf-dvm" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u root --pass-io --no-gui --no-autostart $D true 2>/dev/null && break; sleep 1; done
echo "disp=$D"; sleep 10
echo "=== after Qubes' own call (stock)"; qvm-run -u user -p --no-gui --no-autostart $D "$Q"
journalctl -u qubesd --since -2min --no-pager 2>/dev/null | grep -i "monitor layout" | tail -2 | cut -c1-160
echo "=== manual call as default user, input '1920 1200 0 0'"
printf '%s\n' '1920 1200 0 0' | qvm-run -q --service --no-autostart $D qubes.SetMonitorLayout; sleep 3
qvm-run -u user -p --no-gui --no-autostart $D "$Q"
echo "=== manual call again, input '1920 1200 0 0 508 317'"
printf '%s\n' '1920 1200 0 0 508 317' | qvm-run -q --service --no-autostart $D qubes.SetMonitorLayout; sleep 3
qvm-run -u user -p --no-gui --no-autostart $D "$Q"
echo "=== service definition in VM"
qvm-run -u root -p --no-gui --no-autostart $D 'ls -la /etc/qubes-rpc/qubes.SetMonitorLayout; cat /etc/qubes-rpc/qubes.SetMonitorLayout; cat /etc/qubes/rpc-config/qubes.SetMonitorLayout 2>/dev/null'
qvm-kill $D; kill $H 2>/dev/null; wait
