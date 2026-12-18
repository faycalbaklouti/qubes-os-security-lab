#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
qvm-run -q --no-gui --dispvm=e2e-tbf-dvm-net -- 'sleep 900' &
H=$!
for i in $(seq 90); do D=$(qvm-ls --raw-data --fields name,class,state,template | awk -F'|' '$2=="DispVM" && $3=="Running" && $4=="e2e-tbf-dvm-net" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u root --pass-io --no-gui --no-autostart $D true 2>/dev/null && break; sleep 1; done
echo "disp=$D"
qvm-run -u user -p --no-gui --no-autostart $D 'nohup torbrowser --marionette > /tmp/tb-out.log 2>&1 & sleep 25; pgrep -af firefox | cut -c1-150 | head -3; tail -15 /tmp/tb-out.log | cut -c1-200; ss -ltnp 2>/dev/null | grep -E "2828|firefox" | head' 2>&1
qvm-kill $D >/dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
