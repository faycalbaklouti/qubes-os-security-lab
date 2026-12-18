#!/bin/bash
# Thread names of a healthy Tor Browser's parent process, digits removed, in a
# fresh disposable: the source of the capture kit's list of thread names.
cd /root/e2e/FORUM-TB-FREEZE-20261218 || exit 1
DVM=e2e-tbf-dvm
find_disp() { qvm-ls --raw-data --fields name,class,state,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3=="Running" && $4==t {print $1; exit}'; }
in_disp() { qvm-run -q -u user --pass-io --no-gui --no-autostart "$D" "$@"; }
names() {
  in_disp 'P=$(pgrep -u user -o -f "firefox.real --allow-remote"); echo "threads of the parent process ($P):"; for t in /proc/$P/task/*; do cat "$t/comm"; done | sed "s/[0-9][0-9]*//g" | sort | uniq -c'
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
names > logs/thread-names-15s.txt 2>&1
sleep 45
names > logs/thread-names-60s.txt 2>&1
cat logs/thread-names-15s.txt logs/thread-names-60s.txt
qvm-kill "$D" > /dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
