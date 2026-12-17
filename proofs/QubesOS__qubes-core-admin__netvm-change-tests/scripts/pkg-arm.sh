#!/bin/bash
# usage: pkg-arm.sh <label> [full]   (installed qubes-core-dom0, qubesd running)
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/lib.sh
label=$1; full=${2:-}
say "package arm $label: $(rpm -q qubes-core-dom0), net.py sha256 $(sha256sum /usr/lib/python3*/site-packages/qubes/vm/mix/net.py | cut -c1-16)"
for q in $(qvm-ls --running --raw-list); do
  case $q in dom0|$P-*) continue;; esac
  [ "$(qvm-prefs $q klass)" = TemplateVM ] && continue
  if qvm-prefs $q | grep -q -E '^netvm +D '; then echo "ABORT: running qube $q of another lane follows default_netvm"; exit 3; fi
done
netup
qvm-check -q $PVH 2>/dev/null || qvm-create --class AppVM --template $T --label orange --prop memory=400 --prop maxmem=800 $PVH
qvm-prefs -D $PVH netvm
echo "default_netvm before: $(qubes-prefs default_netvm) ($(qubes-prefs | awk '$1=="default_netvm"{print $2}'))"
step qubes-prefs default_netvm $A
qvm-check -q --running $PVH || qvm-start $PVH
echo "$PVH netvm: $(qvm-prefs $PVH | awk '$1=="netvm"{print $2, $3}')"; domids; vifs $PVH; ping1 $PVH
step qubes-prefs default_netvm $A
sleep 3
echo "after setting default_netvm to its current value: $PVH netvm $(qvm-prefs $PVH netvm)"; vifs $PVH; ping1 $PVH
if [ "$full" = full ]; then
  say "$label: inherited net qube to an explicit one, while running"
  testip $A up; testip $B up
  step qvm-prefs $PVH netvm $B
  testip $A down; vifs $PVH; pingd $PVH; testip $A up
  say "$label: to none while running"
  step qvm-prefs $PVH netvm ''
  vifs $PVH; ping1 $PVH
  say "$label: paused change to none, then resume"
  step qvm-prefs $PVH netvm $A
  sleep 2; vifs $PVH; pingd $PVH
  qvm-pause $PVH
  step qvm-prefs $PVH netvm ''
  echo "deferred-netvm-original while paused: [$(qvm-features $PVH deferred-netvm-original 2>&1)]"
  qvm-unpause $PVH; sleep 5
  vifs $PVH; echo "deferred-netvm-original after resume: [$(qvm-features $PVH deferred-netvm-original 2>&1)]"; ping1 $PVH
  say "$label: paused change to another net qube, then resume"
  step qvm-prefs $PVH netvm $A
  sleep 2; pingd $PVH
  qvm-pause $PVH
  step qvm-prefs $PVH netvm $B
  echo "deferred-netvm-original while paused: [$(qvm-features $PVH deferred-netvm-original 2>&1)]"
  qvm-unpause $PVH; sleep 5
  testip $A down; vifs $PVH; echo "deferred-netvm-original after resume: [$(qvm-features $PVH deferred-netvm-original 2>&1)]"; pingd $PVH; testip $A up
  say "$label: HVM with the PV network driver, to another net qube while running"
  qvm-check -q $HVM 2>/dev/null || qvm-create --class AppVM --template $T --label yellow --prop virt_mode=hvm --prop memory=1000 --prop maxmem=1000 $HVM
  qvm-prefs $HVM netvm $A
  qvm-check -q --running $HVM || qvm-start $HVM
  sleep 5; vifs $HVM; dmvifs $HVM; pingd $HVM
  step qvm-prefs $HVM netvm $B
  testip $A down; sleep 2; vifs $HVM; dmvifs $HVM; pingd $HVM; testip $A up
  qvm-shutdown --wait --timeout 120 $HVM
fi
qvm-shutdown --wait --timeout 120 $PVH
step qubes-prefs -D default_netvm
echo "default_netvm restored: $(qubes-prefs | awk '$1=="default_netvm"{print $2, $3}')"
