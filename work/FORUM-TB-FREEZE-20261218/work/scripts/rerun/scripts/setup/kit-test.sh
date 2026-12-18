#!/bin/bash
# Capture kit on a healthy Tor Browser: started from the app menu's path in a
# fresh disposable, then the kit run as user inside it.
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
qvm-run -q -a --service --dispvm=$DVM -- qubes.StartApp+janondisttorbrowser > /dev/null 2>&1 &
H=$!
D=
for _ in $(seq 120); do
  D=$(find_disp)
  [ -n "$D" ] && in_disp 'pgrep -f "firefox.real --allow-remote"' > /dev/null 2>&1 && break
  sleep 1
done
echo "disp=$D"
sleep 15
run_kit healthy
qvm-kill "$D" > /dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
