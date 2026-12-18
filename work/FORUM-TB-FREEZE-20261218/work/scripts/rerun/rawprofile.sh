#!/bin/bash
# Lab only: one raw profile of a healthy Tor Browser in a throwaway disposable,
# to inspect the frame names Gecko writes; the file stays in the lab.
cd /root/e2e/FORUM-TB-FREEZE-20261218 || exit 1
DVM=e2e-tbf-dvm
find_disp() { qvm-ls --raw-data --fields name,class,state,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3=="Running" && $4==t {print $1; exit}'; }
in_disp() { qvm-run -q -u user --pass-io --no-gui --no-autostart "$D" "$@"; }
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
in_disp 'cat > /home/user/watch-downloads.sh' < scripts/watch-downloads.sh
in_disp 'nohup bash /home/user/watch-downloads.sh < /dev/null > /tmp/watch.log 2>&1 & true'
in_disp 'p=$(pgrep -u user -f "firefox.real --allow-remote" | head -1); echo "pid=$p comm=$(cat /proc/$p/comm)"; echo "usr1 $(date +%s.%N)"; kill -USR1 $p; sleep 10; echo "usr2 $(date +%s.%N)"; kill -USR2 $p; sleep 30; ls -la /home/user/.tb/tor-browser/Browser/Downloads/'
in_disp 'cat /home/user/.tb/tor-browser/Browser/Downloads/profile_0_*.json' > logs/raw-healthy-profile.json
in_disp 'cat /tmp/watch.log' > logs/raw-healthy-watch.txt
qvm-kill "$D" > /dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
ls -la logs/raw-healthy-profile.json; cat logs/raw-healthy-watch.txt
