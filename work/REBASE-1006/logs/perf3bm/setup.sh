#!/bin/bash
# REBASE-1006: throwaway qubes for the core-admin#1006 rerun (no lock needed for own e2e qubes)
set -u
D=/root/e2e/REBASE-1006
P=e2e-rebase-1006
mk() {
  local q=$P-$1
  qvm-check -q $q 2>/dev/null || qvm-create -q --class AppVM --template fedora-44-xfce --label red $q
  qvm-prefs -q $q memory $2
  qvm-prefs -q $q maxmem $3
  qvm-prefs -q $q netvm ''
}
for v in m1 m2 m3; do mk $v 400 4000; done
mk m4 400 2000
for v in p1 p2 p3 p4; do mk $v 400 8000; done
mk s1 1000 1000
for v in m1 m2 m3 m4 p1 p2 p3 p4; do
  q=$P-$v
  qvm-start -q $q
  for f in churn.py hold.py hold2.py; do qvm-run -q -u user --pass-io $q "cat > /home/user/$f" < $D/bin/$f; done
  echo "$q: $(qvm-run -p -u user $q 'ls /home/user/*.py' | tr '\n' ' ')"
  qvm-shutdown -q --wait $q
done
qvm-start -q $P-s1 && echo "$P-s1 starts" && qvm-shutdown -q --wait $P-s1
qvm-ls --raw-data --fields NAME,STATE,MEMORY,MAXMEM | grep $P
