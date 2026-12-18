#!/bin/bash
# Capture kit on a main thread made to spin on purpose: Marionette runs
# while (true) {} in the browser's chrome context, the detector checks the
# window, then the kit runs as user.
cd /root/e2e/FORUM-TB-FREEZE-20261218 || exit 1
DVM=e2e-tbf-dvm
find_disp() { qvm-ls --raw-data --fields name,class,state,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3=="Running" && $4==t {print $1; exit}'; }
in_disp() { qvm-run -q -u user --pass-io --no-gui --no-autostart "$D" "$@"; }
run_kit() {
  in_disp 'cat > /home/user/tb-freeze-capture.sh' < capture-kit/tb-freeze-capture.sh
  in_disp 'cat > /home/user/watch-downloads.sh' < scripts/watch-downloads.sh
  in_disp 'nohup bash /home/user/watch-downloads.sh < /dev/null > /tmp/watch.log 2>&1 & true'
  in_disp 'echo "start $(date +%s.%N)"; bash /home/user/tb-freeze-capture.sh; echo "exit=$? end $(date +%s.%N)"' > "logs/$1-kit-run.txt" 2>&1
  sleep 15
  in_disp 'cat /home/user/tb-freeze-report.txt' > "logs/$1-report.txt"
  in_disp 'echo "Downloads 15 s after the kit:"; ls -la /home/user/.tb/tor-browser/Browser/Downloads/; echo "profile file changes:"; cat /tmp/watch.log' > "logs/$1-downloads.txt" 2>&1
  cat "logs/$1-kit-run.txt"; cat "logs/$1-downloads.txt"; head -20 "logs/$1-report.txt"
}
qvm-run -q --no-gui --dispvm=$DVM -- 'sleep 900' &
H=$!
D=
for _ in $(seq 120); do
  D=$(find_disp)
  [ -n "$D" ] && qvm-run -q -u root --pass-io --no-gui --no-autostart "$D" true 2> /dev/null && break
  sleep 1
done
echo "disp=$D"
in_disp 'cat > /home/user/tbf_spin.py' < scripts/tbf_spin.py
qvm-run -q -u user --no-gui --no-autostart "$D" 'torbrowser --marionette -remote-allow-system-access > /tmp/tb-out.log 2>&1' &
T=$!
for _ in $(seq 90); do in_disp 'pgrep -f "firefox.real --allow-remote"' > /dev/null 2>&1 && break; sleep 1; done
sleep 20
in_disp 'timeout 60 python3 /home/user/tbf_spin.py'
sleep 8
echo "=== detector"
qvm-run -u root --pass-io --no-gui --no-autostart "$D" 'SETTLE=0 WAIT_WINDOW=20 python3 -' < scripts/tbf_detect.py > logs/spin-detect.json
python3 -c "import json; r=json.load(open('logs/spin-detect.json')); print(r['verdict'], r['main_thread'], r.get('ping'), r.get('repaint'))"
echo "=== kit"
run_kit spin
qvm-kill "$D" > /dev/null 2>&1; kill $H $T 2>/dev/null; wait 2>/dev/null
