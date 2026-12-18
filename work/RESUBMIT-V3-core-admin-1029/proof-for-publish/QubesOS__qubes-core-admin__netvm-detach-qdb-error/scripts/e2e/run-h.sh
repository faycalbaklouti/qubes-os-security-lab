#!/bin/bash
# Run H on dom0 under /root/e2e/LOCK (QubesOS/qubes-core-admin#1044, held revision with the QubesDB catch).
# H: default_netvm change while the middle client's dom0-side qubesdb-daemon is stopped.
# H2: the same while the new net qube's daemon is stopped (a shared failure).
# R: direct netvm change to none while the libvirt detach fails, then the same change again.
# G: run G's libvirt detach failure and regression cases, on the revision only.
# Arms: stock 4.3.53-1 (R), the posted package .r1044 (H, H2, R), the revision .r1044q (G, H, H2, R).
# Restores the stock package and the unset default_netvm on exit.
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/qdb/lib.sh
exec > >(tee -a $R/logs/run-h.log) 2>&1

ORIG_DEFAULT=
restore() {
  echo "[restore] $(ts)"
  if [ "$(rpm -q qubes-core-dom0)" != qubes-core-dom0-4.3.53-1.fc41.noarch ]; then swap_core $STOCK_CORE; fi
  if [ -n "$ORIG_DEFAULT" ]; then qubes-prefs -D default_netvm; echo "[restore] after qubes-prefs -D default_netvm: $(default_state)"; fi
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
for f in $STOCK_CORE $POSTED_CORE $REV_CORE; do echo "package $(basename $f): sha256 $(sha256sum $f | cut -d' ' -f1)"; done
default_state
if ! qubes-prefs | grep -q -E '^default_netvm +D '; then echo "ABORT: default_netvm is set on this host"; flock -u 9; exit 2; fi
ORIG_DEFAULT=unset
trap 'echo "[exit] $(ts)"; restore; rpmv > $R/logs/rpmv-after-h.txt; swaplog "END (part H): qubes-core-dom0 $(rpm -q qubes-core-dom0) (rpm -V $(diff -q $R/logs/rpmv-before-h.txt $R/logs/rpmv-after-h.txt >/dev/null && echo same as before || echo DIFFERS)), default_netvm $(qubes-prefs | awk "\$1==\"default_netvm\"{print \$2, \$3}"), test qubes $P-* removed ($(qvm-ls --raw-list | grep -c "^$P-") left), LOCK released (boot_id $BOOT)"; flock -u 9' EXIT
rpmv > $R/logs/rpmv-before-h.txt
halted_default=$(for q in $(qvm-ls --raw-data --fields NAME,STATE | awk -F'|' '$2=="Halted"{print $1}'); do qvm-prefs $q | grep -q -E '^netvm +D ' && echo $q; done | wc -l)
swaplog "START (part H): default_netvm change with a QubesDB failure for one qube and for the new net qube, and a retried direct netvm change (qubes-core-admin#1044): qubes-core-dom0 4.3.53-1 -> 4.3.53-1.r1044 -> 4.3.53-1.r1044q -> 4.3.53-1; throwaway qubes $P-*; default_netvm set to $A/$B/$C during the arms and unset again at the end ($halted_default halted qubes follow the default meanwhile); holding LOCK (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"

say "setup: net qubes $A $B (running) and $C (halted), clients $Q1 $Q2 $Q3 (PVH, default netvm)"
for q in $(qvm-ls --raw-list | grep "^$P-"); do echo "  removing leftover $q"; qvm-kill $q 2>/dev/null; qvm-remove -f $q >/dev/null 2>&1; done
guard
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
loop_order

say "dry check of the QubesDB failure method on $Q2 (stock package)"
open_qdb $Q2
stop_qdb $Q2
t0=$(date +%s)
qvm-features $Q2 $PROBE 1; echo "  qvm-features $Q2 $PROBE 1 with its daemon stopped: exit $?"
sleep 2
journal_since $t0 | sed 's/^/  j /'
if ! journalctl -u qubesd --since "@$t0" --no-pager -o cat | grep -q "DisconnectedError"; then
  echo "DRY-CHECK-FAILED: no DisconnectedError at the QubesDB write; arms not run (inconclusive)"; exit 4
fi
qvm-features -D $Q2 $PROBE 2>/dev/null
restart_q $Q2
state "dry check done"

failing_change() {  # $1 arm label (run G)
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
regressions() {  # $1 arm label (run G)
  say "$1: ordinary switch"
  reset_to_a
  switch "$1 ordinary switch" qubes-prefs default_netvm $B
  state "$1 after ordinary switch"
  pings $B_IP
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
qdb_client() {  # $1 arm label (run H)
  say "$1: default_netvm $A -> $B while the dom0 qubesdb-daemon of $Q2 is stopped"
  reset_to_a
  open_qdb $Q2
  state "$1 before"
  pings $A_IP
  stop_qdb $Q2
  switch "$1 qubesdb client" qubes-prefs default_netvm $B
  state "$1 after"
  pings $A_IP $B_IP
  restart_q $Q2
  state "$1 after restarting $Q2"
}
qdb_shared() {  # $1 arm label (run H2)
  say "$1: default_netvm $A -> $B while the dom0 qubesdb-daemon of $B is stopped"
  reset_to_a
  loop_order
  open_qdb $B
  state "$1 before"
  pings $A_IP
  stop_qdb $B
  switch "$1 qubesdb shared" qubes-prefs default_netvm $B
  state "$1 after"
  pings $A_IP $B_IP
  echo "  cleanup: clients and $B halted, default back to $A, then started again"
  for q in $Q1 $Q2 $Q3; do qvm-kill $q 2>/dev/null; done
  qvm-kill $B
  qubes-prefs default_netvm $A
  qvm-start $B; testip $B $B_IP
  for q in $Q1 $Q2 $Q3; do qvm-start $q; done
  state "$1 after cleanup"
}
retry_direct() {  # $1 arm label (run R)
  say "$1: direct netvm change of $Q2 to none while the libvirt detach fails, then the same change again"
  reset_to_a
  break_vif $Q2
  switch "$1 direct none, first attempt" qvm-prefs $Q2 netvm ''
  state "$1 after the first attempt"
  switch "$1 direct none, second attempt" qvm-prefs $Q2 netvm ''
  state "$1 after the second attempt"
  restart_q $Q2
}

say "ARM 1: stock $(rpm -q qubes-core-dom0)"
header arm-stock
retry_direct stock

say "ARM 2: the posted package (#1044 head 21dfb6c8)"
swap_core $POSTED_CORE
header arm-posted
qdb_client posted
qdb_shared posted
retry_direct posted

say "ARM 3: the revision (QubesDB catch)"
swap_core $REV_CORE
header arm-revision
failing_change revision
regressions revision
qdb_client revision
qdb_shared revision
retry_direct revision

say "done"
echo "RUN-H-DONE $(ts)"
