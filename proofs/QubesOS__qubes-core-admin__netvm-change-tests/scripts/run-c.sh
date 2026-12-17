#!/bin/bash
# Part C on dom0: the integration windows part B left; qubesd is stopped only during each short window
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/lib.sh
exec > >(tee -a $R/logs/run-c.log) 2>&1
N=qubes.tests.integ.network/VmNetworking_$T
N6=qubes.tests.integ.network_ipv6/VmIPv6Networking_$T
export QUIET_NEED=2 QUIET_MAX=30
restore() {
  rpm -q xen-libs | grep -q '\.fix' && swap_xen $R/rpms/official-xen
  rpm -q xen-hvm-stubdom-linux | grep -q '\.fix' && swap_stubdom $R/rpms/official-stubdom
  systemctl is-active -q qubesd || { systemctl start qubesd; waitqubesd; }
  echo "[restore] $(ts) $(rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' ') qubesd $(systemctl is-active qubesd)"
}
exec 9>/root/e2e/LOCK
echo "waiting for 5 quiet minutes and a free LOCK $(ts)"
got=
for k in $(seq 1 60); do
  quietfor 5 600 || { echo "no quiet window $(ts)"; exit 1; }
  if flock -n 9; then
    if busy >/dev/null; then flock -u 9; else got=1; break; fi
  else
    echo "  $(hm) LOCK held by another lane"; sleep 60
  fi
done
[ -n "$got" ] || { echo "no quiet window with a free LOCK $(ts)"; exit 1; }
trap 'echo "[exit] $(ts)"; restore' EXIT
rm -f $R/STOP-B
echo "LOCK taken on a quiet host $(ts)"
BOOT=$(boot)
swaplog "START (part C): the integration windows part B did not finish, for qubes-core-admin#1029 (HVM netvm tests) and the netvm handler change: stock packages, xen-libs and stubdom builds of qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78, stock again, then the network tests with the handler change (trees 4.3.53 + commits on PYTHONPATH). qubesd is stopped only during each window of two or three tests, each window starts after 2 quiet minutes, and qubes-guid is started for the test qubes. Holding LOCK; test qubes test-inst-* (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
header start-c
rpmv > $R/logs/rpmv-before-c.txt

say "C0: stock packages"
bash $R/integ.sh $R/trees/t43-tests stock-v4 $N/test_115 $N/test_116
bash $R/integ.sh $R/trees/t43-tests stock-v6 $N6/test_115 $N6/test_116

say "C1: xen-libs and stubdom builds of the two fixes"
if quietfor 2 30; then
  swap_xen $R/rpms/fix-xen-v7; swap_stubdom $R/rpms/fix-stubdom
  header fix-c
  bash $R/integ.sh $R/trees/t43-tests fix-v4 $N/test_115 $N/test_116
  bash $R/integ.sh $R/trees/t43-tests fix-v6 $N6/test_115 $N6/test_116

  say "C2: stock xen-libs and stubdom again"
  swap_xen $R/rpms/official-xen; swap_stubdom $R/rpms/official-stubdom
  header reverted-c
  bash $R/integ.sh $R/trees/t43-tests reverted-v4 $N/test_115 $N/test_116
  bash $R/integ.sh $R/trees/t43-tests reverted-v6 $N6/test_115 $N6/test_116
else
  echo "SKIP C1 and C2: the host was not quiet before the package swap"
fi

say "C3: stock packages, the network tests with the handler change"
bash $R/integ.sh $R/trees/t43-move move-a $N/test_000 $N/test_110 $N/test_111
bash $R/integ.sh $R/trees/t43-move move-b $N/test_001
bash $R/integ.sh $R/trees/t43-move move-c $N/test_112 $N/test_113 $N/test_114

say "cleanup C"
restore
for q in $PVH $HVM $WIN $A $B; do qvm-check -q $q 2>/dev/null && { qvm-kill $q 2>/dev/null; qvm-remove -f $q; }; done
rpmv > $R/logs/rpmv-after-c.txt
if diff -q $R/logs/rpmv-before-c.txt $R/logs/rpmv-after-c.txt >/dev/null; then rpmvs="same as before"; else rpmvs="DIFFERS"; diff $R/logs/rpmv-before-c.txt $R/logs/rpmv-after-c.txt; fi
header end-c
swaplog "END (part C): stock xen 4.19.6-7 and stubdom 4.3.4-1 installed (rpm -V $rpmvs), qubesd running, throwaway qubes e2e-r1029t-* removed ($(qvm-ls --raw-list | grep -c "^$P-") left), test-inst qubes left: $(qvm-ls --raw-list | grep -c '^test-inst-'), LOCK released (boot_id $BOOT)"
flock -u 9
trap - EXIT
echo "RUN-C-DONE $(ts)"
