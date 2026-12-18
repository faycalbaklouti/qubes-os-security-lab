#!/bin/bash
cd /root/e2e/FORUM-TB-FREEZE-20261218
qvm-run -q --no-gui --dispvm=e2e-tbf-dbg-dvm-nl -- 'sleep 600' &
H=$!
for i in $(seq 90); do D=$(qvm-ls --raw-data --fields name,class,state,template | awk -F'|' '$2=="DispVM" && $3=="Running" && $4=="e2e-tbf-dbg-dvm-nl" {print $1; exit}'); [ -n "$D" ] && qvm-run -q -u root --pass-io --no-gui --no-autostart $D true 2>/dev/null && break; sleep 1; done
printf '%s\n' '1920 1200 0 0' | qvm-run -q -p --service --no-autostart $D qubes.SetMonitorLayout
qvm-run -q --service --no-autostart $D qubes.StartApp+janondisttorbrowser >/dev/null 2>&1 &
for i in $(seq 60); do qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'pgrep -f "firefox.real --allow-remote"' >/dev/null 2>&1 && break; sleep 1; done
sleep 15
qvm-run -u root -p --no-gui --no-autostart $D 'bash -s' <<'EOF'
P=$(pgrep -f 'firefox.real --allow-remote' | head -1); echo "pid=$P"
nohup gdb -q -batch -p $P -ex 'handle SIGUSR1 nostop noprint pass' -ex 'handle SIGUSR2 nostop noprint pass' -ex 'handle SIGPROF nostop noprint pass' -ex 'handle SIG32 nostop noprint pass' -ex 'handle SIG33 nostop noprint pass' -ex 'handle SIG34 nostop noprint pass' -ex 'handle SIG35 nostop noprint pass' -ex 'thread 1' -ex 'call (unsigned int)sleep(40)' > /tmp/gdb-block.log 2>&1 &
sleep 12; echo "main thread now: $(grep State /proc/$P/task/$P/status)"
EOF
qvm-run -q -u user --pass-io --no-gui --no-autostart $D 'cat > /home/user/tb-freeze-capture.sh' < scripts/tb-freeze-capture.sh
qvm-run -u user -p --no-gui --no-autostart $D 'bash /home/user/tb-freeze-capture.sh >/dev/null; cat /home/user/tb-freeze-report.txt' > logs/blocked-report.txt
qvm-run -u root -p --no-gui --no-autostart $D 'sleep 20; cat /tmp/gdb-block.log | tail -5'
qvm-kill $D >/dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
head -8 logs/blocked-report.txt
