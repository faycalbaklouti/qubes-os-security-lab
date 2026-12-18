#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
echo "$(date -u +%FT%TZ) note: synthetic spin validation (Marionette while(true)) in one e2e-tbf-dvm-net disposable during E1" >> logs/notes.txt
qvm-run -q --no-gui --dispvm=e2e-tbf-dvm-net -- 'sleep 900' &
H=$!
for i in $(seq 90); do D=$(qvm-ls --raw-data --fields name,class,state,template | awk -F'|' '$2=="DispVM" && $3=="Running" && $4=="e2e-tbf-dvm-net" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u root --pass-io --no-gui --no-autostart $D true 2>/dev/null && break; sleep 1; done
echo "disp=$D"
qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'cat > /home/user/tbf_spin.py' < scripts/tbf_spin.py
qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'cat > /home/user/tb-freeze-capture.sh' < scripts/tb-freeze-capture.sh
qvm-run -q -u user --no-gui --no-autostart $D 'torbrowser --marionette -remote-allow-system-access > /tmp/tb-out.log 2>&1' &
T=$!
for i in $(seq 90); do qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'pgrep -f "firefox.real --allow-remote"' >/dev/null 2>&1 && break; sleep 1; done
sleep 20
qvm-run -u user -p --no-gui --no-autostart $D 'timeout 60 python3 /home/user/tbf_spin.py'
sleep 8
echo "=== detector"
qvm-run -u root --pass-io --no-gui --no-autostart $D 'SETTLE=0 WAIT_WINDOW=20 python3 -' < scripts/tbf_detect.py > logs/spin-detect.json
python3 -c "import json; r=json.load(open('logs/spin-detect.json')); print(r['verdict'], r['main_thread'], r.get('ping'), r.get('window'), r.get('repaint'))" 2>&1
echo "=== kit"
qvm-run -u user -p --no-gui --no-autostart $D 'bash /home/user/tb-freeze-capture.sh >/dev/null; cat /home/user/tb-freeze-report.txt' > logs/spin-report.txt
head -12 logs/spin-report.txt
qvm-kill $D >/dev/null 2>&1; kill $H $T 2>/dev/null; wait 2>/dev/null
