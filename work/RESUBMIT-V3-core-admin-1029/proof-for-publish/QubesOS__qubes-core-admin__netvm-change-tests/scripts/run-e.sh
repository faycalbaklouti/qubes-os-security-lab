#!/bin/bash
# Part E on dom0, after part D: the HVM tests with the address deleted in the old net qube (tree t43-tests3), stock, both fixes, stock again
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/lib.sh
exec > >(tee -a $R/logs/run-e.log) 2>&1
N=qubes.tests.integ.network/VmNetworking_$T
N6=qubes.tests.integ.network_ipv6/VmIPv6Networking_$T
TR=$R/trees/t43-tests3
export QUIET_NEED=2 QUIET_MAX=30
restore() {
  rpm -q xen-libs | grep -q '\.fix' && swap_xen $R/rpms/official-xen
  rpm -q xen-hvm-stubdom-linux | grep -q '\.fix' && swap_stubdom $R/rpms/official-stubdom
  systemctl is-active -q qubesd || { systemctl start qubesd; waitqubesd; }
  echo "[restore] $(ts) $(rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' ') qubesd $(systemctl is-active qubesd)"
}
echo "waiting for part D to end $(ts)"
for i in $(seq 1 720); do
  grep -q -E '^RUN-D-DONE|^\[exit\]' $R/logs/run-d.log && ! ps -eo args | grep -q "^bash $R/run-d.sh$" && break
  sleep 30
done
grep -q '^RUN-D-DONE' $R/logs/run-d.log || { echo "part D did not finish cleanly, not running part E $(ts)"; exit 1; }
exec 9>/root/e2e/LOCK
got=
for k in $(seq 1 60); do
  quietfor 2 600 || { echo "no quiet window $(ts)"; exit 1; }
  if flock -n 9; then
    if busy >/dev/null; then flock -u 9; else got=1; break; fi
  else
    echo "  $(hm) LOCK held by another lane"; sleep 60
  fi
done
[ -n "$got" ] || { echo "no quiet window with a free LOCK $(ts)"; exit 1; }
trap 'echo "[exit] $(ts)"; restore' EXIT
echo "LOCK taken on a quiet host $(ts)"
BOOT=$(boot)
swaplog "START (part E): the qubes-core-admin#1029 HVM tests with the address deleted in the old net qube (tree 4.3.53 + commit on PYTHONPATH), IPv4 and IPv6 classes: stock packages, xen-libs and stubdom builds of qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78, stock again; qubesd stopped only during each window of two tests, each window after 2 quiet minutes, qubes-guid started for the test qubes. Holding LOCK; test qubes test-inst-* (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
header start-e
rpmv > $R/logs/rpmv-before-e.txt

say "E0: stock packages"
bash $R/integ.sh $TR stock3-v4 $N/test_115 $N/test_116
bash $R/integ.sh $TR stock3-v6 $N6/test_115 $N6/test_116

say "E1: xen-libs and stubdom builds of the two fixes"
if quietfor 2 30; then
  swap_xen $R/rpms/fix-xen-v7; swap_stubdom $R/rpms/fix-stubdom
  header fix-e
  bash $R/integ.sh $TR fix3-v4 $N/test_115 $N/test_116
  bash $R/integ.sh $TR fix3-v6 $N6/test_115 $N6/test_116

  say "E2: stock xen-libs and stubdom again"
  swap_xen $R/rpms/official-xen; swap_stubdom $R/rpms/official-stubdom
  header reverted-e
  bash $R/integ.sh $TR reverted3-v4 $N/test_115 $N/test_116
  bash $R/integ.sh $TR reverted3-v6 $N6/test_115 $N6/test_116
else
  echo "SKIP D1 and E2: the host was not quiet before the package swap"
fi

say "cleanup E"
restore
rpmv > $R/logs/rpmv-after-e.txt
if diff -q $R/logs/rpmv-before-e.txt $R/logs/rpmv-after-e.txt >/dev/null; then rpmvs="same as before"; else rpmvs="DIFFERS"; diff $R/logs/rpmv-before-e.txt $R/logs/rpmv-after-e.txt; fi
header end-e
swaplog "END (part E): stock xen 4.19.6-7 and stubdom 4.3.4-1 installed (rpm -V $rpmvs), qubesd running, test-inst qubes left: $(qvm-ls --raw-list | grep -c '^test-inst-'), LOCK released (boot_id $BOOT)"
flock -u 9
trap - EXIT
echo "RUN-E-DONE $(ts)"
