#!/bin/bash
# The capture kit's report code run on the raw profile of a healthy lab browser,
# inside a fresh disposable that has the real omni.ja archives and paths. The
# raw profile stays in the lab; only the filtered output is kept.
cd /root/e2e/FORUM-TB-FREEZE-20261218 || exit 1
DVM=e2e-tbf-dvm
find_disp() { qvm-ls --raw-data --fields name,class,state,template | awk -F'|' -v t="$DVM" '$2=="DispVM" && $3=="Running" && $4==t {print $1; exit}'; }
in_disp() { qvm-run -q -u user --pass-io --no-gui --no-autostart "$D" "$@"; }
qvm-run -q --dispvm=$DVM --no-gui -- sleep 900 > /dev/null 2>&1 &
H=$!
D=
for _ in $(seq 120); do
  D=$(find_disp)
  [ -n "$D" ] && in_disp true > /dev/null 2>&1 && break
  sleep 1
done
echo "disp=$D"
in_disp 'mkdir -p /tmp/f/work && cd /tmp/f/work && touch threads-before threads-after main-before main-after'
in_disp 'cat > /tmp/f/raw.json' < logs/raw-healthy-profile.json
in_disp 'cat > /tmp/f/report.py' < capture-kit/report.py
in_disp 'cd /tmp/f && python3 report.py /tmp/f/raw.json /tmp/f/work 100 1 > out.txt; echo "exit=$? redacted=$(grep -c "<redacted>" out.txt) js=$(grep -c "^  js:" out.txt)"; cat out.txt' > logs/raw-profile-filtered.txt 2>&1
head -3 logs/raw-profile-filtered.txt
qvm-kill "$D" > /dev/null 2>&1; kill $H 2>/dev/null; wait 2>/dev/null
