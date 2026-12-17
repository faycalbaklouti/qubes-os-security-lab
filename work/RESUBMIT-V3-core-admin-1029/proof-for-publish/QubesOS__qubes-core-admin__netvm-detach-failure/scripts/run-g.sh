#!/bin/bash
# Part G on dom0 (rerun of part F with the reset fixed: clients back to the default netvm before every scenario) under /root/e2e/LOCK: default_netvm change with a libvirt detach failure for one qube
# (QubesOS/qubes-core-admin#1044 revision). Arms: stock 4.3.53-1, the draft package (.r1029),
# the revision (.r1044), stock again. Restores the stock package and the unset default_netvm on exit.
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/ben3/lib.sh
exec > >(tee -a $R/logs/run-g.log) 2>&1

ORIG_DEFAULT=
restore() {
  echo "[restore] $(ts)"
  if [ "$(rpm -q qubes-core-dom0)" != qubes-core-dom0-4.3.53-1.fc41.noarch ]; then swap_core $STOCK_CORE; fi
  if [ -n "$ORIG_DEFAULT" ]; then qubes-prefs -D default_netvm; fi
  for q in $Q1 $Q2 $Q3 $A $B $C; do
    qvm-check -q $q 2>/dev/null || continue
    qvm-check -q --running $q 2>/dev/null && qvm-kill $q 2>/dev/null
    qvm-remove -f $q >/dev/null 2>&1 || echo "  WARN: qvm-remove $q failed"
  done
  echo "[restore] $(ts) $(rpm -q qubes-core-dom0); $(default_state); test qubes left: $(qvm-ls --raw-list | grep -c "^$P-")"
}

exec 9>/root/e2e/LOCK
echo "waiting for a quiet host and a free LOCK $(ts)"
got=
for i in $(seq 1 480); do
  if ! busy >/dev/null && flock -n 9; then
    busy && flock -u 9 || { got=1; break; }
  fi
  [ $((i % 10)) = 1 ] && { busy || echo "  $(hm) LOCK held by another lane"; }
  sleep 60
done
[ -n "$got" ] || { echo "no quiet window in 8 hours $(ts)"; exit 1; }
echo "LOCK taken on a quiet host $(ts)"
BOOT=$(boot)
header start
if [ "$(rpm -q qubes-core-dom0)" != qubes-core-dom0-4.3.53-1.fc41.noarch ]; then
  echo "ABORT: qubes-core-dom0 is $(rpm -q qubes-core-dom0), not the stock 4.3.53-1"; flock -u 9; exit 2
fi
default_state
if ! qubes-prefs | grep -q -E '^default_netvm +D '; then echo "ABORT: default_netvm is set on this host"; flock -u 9; exit 2; fi
ORIG_DEFAULT=unset
trap 'echo "[exit] $(ts)"; restore; rpmv > $R/logs/rpmv-after-g.txt; swaplog "END (part G): qubes-core-dom0 $(rpm -q qubes-core-dom0) (rpm -V $(diff -q $R/logs/rpmv-before-g.txt $R/logs/rpmv-after-g.txt >/dev/null && echo same as before || echo DIFFERS)), default_netvm $(qubes-prefs | awk "\$1==\"default_netvm\"{print \$2, \$3}"), test qubes $P-* removed ($(qvm-ls --raw-list | grep -c "^$P-") left), LOCK released (boot_id $BOOT)"; flock -u 9' EXIT
rpmv > $R/logs/rpmv-before-g.txt
halted_default=$(for q in $(qvm-ls --raw-data --fields NAME,STATE | awk -F'|' '$2=="Halted"{print $1}'); do qvm-prefs $q | grep -q -E '^netvm +D ' && echo $q; done | wc -l)
swaplog "START (part G): default_netvm change with a libvirt detach failure for one qube (qubes-core-admin#1044): qubes-core-dom0 4.3.53-1 -> 4.3.53-1.r1029 -> 4.3.53-1.r1044 -> 4.3.53-1; throwaway qubes $P-*; default_netvm set to $A/$B/$C during the arms and unset again at the end ($halted_default halted qubes follow the default meanwhile); holding LOCK (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"

say "setup: net qubes $A $B (running) and $C (halted), clients $Q1 $Q2 $Q3 (PVH, default netvm)"
for q in $(qvm-ls --raw-list | grep "^$P-"); do echo "  removing leftover $q"; qvm-kill $q 2>/dev/null; qvm-remove -f $q >/dev/null 2>&1; done
for n in $A $B $C; do
  qvm-create --class AppVM --template $T --label red --prop provides_network=True --prop netvm='' --prop memory=400 --prop maxmem=400 $n
  qvm-features $n service.network-manager ''
done
qvm-start $A; qvm-start $B
testip $A $A_IP; testip $B $B_IP
qubes-prefs default_netvm $A
for q in $Q1 $Q2 $Q3; do
  qvm-create --class AppVM --template $T --label orange --prop memory=400 --prop maxmem=400 $q
  qvm-start $q
done
guard
state "setup done"

say "dry check of the failure method on $Q2"
break_vif $Q2
virsh -c xen:/// dumpxml $Q2 | python3 -c "import sys, lxml.etree as e; r = e.fromstring(sys.stdin.read().encode()); print(e.tostring(r.find('.//interface[@type=\"ethernet\"]')).decode())" > $R/logs/q2-iface.xml
t0=$(date +%s.%N)
timeout 60 virsh -c xen:/// detach-device $Q2 $R/logs/q2-iface.xml; rc=$?
echo "  virsh detach-device exit code $rc after $(awk "BEGIN{printf \"%.1f\", $(date +%s.%N) - $t0}") s"
echo "  $Q1: vifs=[$(vifs $Q1)]  $Q3: vifs=[$(vifs $Q3)]"
if [ $rc = 0 ] || [ "$(vifs $Q2)" != "" ] || [ "$(libvirt_ifaces $Q2)" != 1 ]; then
  echo "DRY-CHECK-FAILED: the method doesn't give a libvirt detach failure here; arms not run (inconclusive)"; exit 4
fi
restart_q $Q2
state "dry check done"

failing_change() {  # $1 arm label
  say "$1: default_netvm $A -> $B while the libvirt detach fails for $Q2"
  reset_to_a
  state "$1 before"
  break_vif $Q2
  switch "$1 failing change" qubes-prefs default_netvm $B
  state "$1 after"
  ping1 $Q1 $B_IP; ping1 $Q3 $B_IP
  restart_q $Q2
  state "$1 after restarting $Q2"
}
same_default() {  # $1 arm label
  say "$1: default_netvm set to its current value"
  reset_to_a
  switch "$1 same default" qubes-prefs default_netvm $A
  state "$1 after same default"
  ping1 $Q1 $A_IP
}
regressions() {  # $1 arm label
  say "$1: ordinary switch"
  reset_to_a
  switch "$1 ordinary switch" qubes-prefs default_netvm $B
  state "$1 after ordinary switch"
  ping1 $Q1 $B_IP; ping1 $Q2 $B_IP; ping1 $Q3 $B_IP
  same_default "$1"
  say "$1: refused change to the halted $C"
  reset_to_a
  switch "$1 refused change" qubes-prefs default_netvm $C
  state "$1 after refused change"
  say "$1: paused qube during the change"
  reset_to_a
  qvm-pause $Q3
  switch "$1 change with $Q3 paused" qubes-prefs default_netvm $B
  state "$1 while $Q3 is paused"
  qvm-unpause $Q3; sleep 8
  state "$1 after unpausing $Q3"
  ping1 $Q3 $B_IP
  say "$1: direct netvm set that fails"
  reset_to_a
  break_vif $Q2
  switch "$1 direct set" qvm-prefs $Q2 netvm $B
  state "$1 after direct set"
  restart_q $Q2
}

say "ARM 1: stock $(rpm -q qubes-core-dom0)"
header arm-stock
failing_change stock
same_default stock

say "ARM 2: the draft package (reviewed head)"
swap_core $DRAFT_CORE
header arm-draft
failing_change draft
regressions draft

say "ARM 3: the revision"
swap_core $REV_CORE
header arm-revision
failing_change revision
regressions revision

say "ARM 4: stock again"
swap_core $STOCK_CORE
header arm-stock-again
failing_change stock-again

say "done"
echo "RUN-G-DONE $(ts)"
