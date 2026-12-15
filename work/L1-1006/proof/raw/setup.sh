#!/bin/bash
# L1-1006: create throwaway qubes (no lock needed) and copy load scripts into them
set -u
D=/root/e2e/L1-1006
for v in m1 m2 m3 m4; do
  q=e2e-l11006-$v
  qvm-check -q $q 2>/dev/null || qvm-create -q --class AppVM --template fedora-44-xfce --label red $q
  qvm-prefs $q memory 400
  qvm-prefs $q maxmem 4000
  qvm-prefs $q netvm ''
done
qvm-prefs e2e-l11006-m4 maxmem 2000
for v in m1 m2 m3 m4; do
  q=e2e-l11006-$v
  qvm-start -q $q
  for f in churn.py hold.py; do qvm-run -q -u user --pass-io $q "cat > /home/user/$f" < $D/$f; done
  echo "$q: $(qvm-run -p -u user $q 'ls /home/user/*.py' | tr '\n' ' ') use_memory_hotplug=$(qvm-features $q | grep -c memory-hotplug)"
  qvm-shutdown -q --wait $q
done
