#!/bin/bash
# Part B on dom0 under /root/e2e/LOCK, integration tests with qubesd stopped (integ.sh waits for a quiet host):
#   1 stock packages: new HVM tests (tree 4.3.53 + tests), network tests with the handler change (tree 4.3.53 + both)
#   2 xen-libs and stubdom images of qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78: new HVM tests
#   3 stock xen-libs and stubdom again: new HVM tests
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/lib.sh
exec > >(tee -a $R/logs/run-b.log) 2>&1
N=qubes.tests.integ.network/VmNetworking_$T
N6=qubes.tests.integ.network_ipv6/VmIPv6Networking_$T
restore() {
  rpm -q xen-libs | grep -q '\.fix' && swap_xen $R/rpms/official-xen
  rpm -q xen-hvm-stubdom-linux | grep -q '\.fix' && swap_stubdom $R/rpms/official-stubdom
  systemctl is-active -q qubesd || { systemctl start qubesd; waitqubesd; }
  echo "[restore] $(ts) $(rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' ') qubesd $(systemctl is-active qubesd)"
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
trap 'echo "[exit] $(ts)"; restore' EXIT
echo "LOCK taken on a quiet host $(ts)"
BOOT=$(boot)
swaplog "START (part B): integration tests for qubes-core-admin#1029 (HVM netvm tests) and the netvm handler change with qubesd stopped (trees 4.3.53 + commits on PYTHONPATH): stock packages; xen-libs and stubdom builds of qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78; stock again. Holding LOCK; test qubes test-inst-*; each window starts only when no other lane is active (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
header start-b
rpmv > $R/logs/rpmv-before-b.txt

say "B1: stock packages"
bash $R/integ.sh $R/trees/t43-tests stock-tests $N/test_115 $N/test_116 $N6/test_115 $N6/test_116
bash $R/integ.sh $R/trees/t43-move move-regress-a $N/test_000 $N/test_001
bash $R/integ.sh $R/trees/t43-move move-regress-b $N/test_110 $N/test_111 $N/test_112 $N/test_113 $N/test_114

say "B2: xen-libs and stubdom builds of the two fixes"
if waitquiet 15; then
  swap_xen $R/rpms/fix-xen-v7; swap_stubdom $R/rpms/fix-stubdom
  header fix-b
  bash $R/integ.sh $R/trees/t43-tests fix-tests $N/test_115 $N/test_116 $N6/test_115 $N6/test_116

  say "B3: stock xen-libs and stubdom again"
  swap_xen $R/rpms/official-xen; swap_stubdom $R/rpms/official-stubdom
  header reverted-b
  bash $R/integ.sh $R/trees/t43-tests reverted-tests $N/test_115 $N/test_116 $N6/test_115 $N6/test_116
else
  echo "SKIP B2 and B3: the host stayed busy before the package swap"
fi

say "cleanup B"
restore
for q in $PVH $HVM $WIN $A $B; do qvm-check -q $q 2>/dev/null && { qvm-kill $q 2>/dev/null; qvm-remove -f $q; }; done
rpmv > $R/logs/rpmv-after-b.txt
if diff -q $R/logs/rpmv-before-b.txt $R/logs/rpmv-after-b.txt >/dev/null; then rpmvs="same as before"; else rpmvs="DIFFERS"; diff $R/logs/rpmv-before-b.txt $R/logs/rpmv-after-b.txt; fi
header end-b
swaplog "END (part B): stock xen 4.19.6-7 and stubdom 4.3.4-1 installed (rpm -V $rpmvs), qubesd running, throwaway qubes e2e-r1029t-* removed ($(qvm-ls --raw-list | grep -c "^$P-") left), test-inst qubes left: $(qvm-ls --raw-list | grep -c '^test-inst-'), LOCK released (boot_id $BOOT)"
flock -u 9
trap - EXIT
echo "RUN-B-DONE $(ts)"
