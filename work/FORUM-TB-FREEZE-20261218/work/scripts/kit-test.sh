#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
qvm-run -q -a --service --dispvm=e2e-tbf-dvm -- qubes.StartApp+janondisttorbrowser > /dev/null 2>&1 &
H=$!
for i in $(seq 90); do D=$(qvm-ls --raw-data --fields name,class,state,template | awk -F'|' '$2=="DispVM" && $3=="Running" && $4=="e2e-tbf-dvm" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'pgrep -f "firefox.real --allow-remote"' >/dev/null 2>&1 && break; sleep 1; done
sleep 15
qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'cat > /home/user/tb-freeze-capture.sh' < scripts/tb-freeze-capture.sh
qvm-run -u user -p --no-gui --no-autostart $D 'bash /home/user/tb-freeze-capture.sh >/dev/null && cat /home/user/tb-freeze-report.txt' > logs/healthy-report.txt
qvm-kill $D >/dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
wc -l logs/healthy-report.txt; head -12 logs/healthy-report.txt
