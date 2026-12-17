#!/bin/bash
# Part A on dom0 under /root/e2e/LOCK, qubesd running throughout; restores the stock packages at the end.
#   1 stock packages: package arm, Windows arm
#   2 qubes-core-dom0 4.3.53 + handler change: package arm with the extra cases; then stock qubes-core-dom0 again
#   3 xen-libs and stubdom images of qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78: Windows arm; then stock again
set -u
. /root/e2e/RESUBMIT-V3-core-admin-1029/lib.sh
exec > >(tee -a $R/logs/run-a.log) 2>&1
restore() {
  rpm -q xen-libs | grep -q '\.fix' && swap_xen $R/rpms/official-xen
  rpm -q xen-hvm-stubdom-linux | grep -q '\.fix' && swap_stubdom $R/rpms/official-stubdom
  rpm -q qubes-core-dom0 | grep -q '\.r1029' && swap_core $STOCK_CORE
  qubes-prefs | grep -q -E '^default_netvm +- ' && qubes-prefs -D default_netvm
  echo "[restore] $(ts) $(rpm -q xen-libs xen-hvm-stubdom-linux qubes-core-dom0 | tr '\n' ' ') default_netvm $(qubes-prefs | awk '$1=="default_netvm"{print $2, $3}')"
}
trap 'echo "[exit] $(ts)"; restore' EXIT
exec 9>/root/e2e/LOCK
echo "waiting for LOCK $(ts)"; flock -w 10800 9 || { echo "LOCK timeout"; exit 1; }
BOOT=$(boot)
swaplog "START (part A): package and Windows arms for the netvm handler change and qubes-core-admin#1029: stock packages; qubes-core-dom0 4.3.53 with the handler change, then stock again; xen-libs and stubdom builds of qubes-vmm-xen#231 and qubes-vmm-xen-stubdom-linux#78, then stock again. Holding LOCK; throwaway qubes e2e-r1029t-*; default_netvm set to e2e-r1029t-fwa during package arms and reset after each; qubesd running (boot_id $BOOT, KSM run=$(cat /sys/kernel/mm/ksm/run))"
header start
rpmv > $R/logs/rpmv-before-a.txt; echo "rpm -V before: $(wc -l < $R/logs/rpmv-before-a.txt) lines"

say "ARM 1: stock packages"
bash $R/pkg-arm.sh stock
bash $R/win-arm.sh stock

say "ARM 2: qubes-core-dom0 with the handler change"
swap_core $PATCHED_CORE
header core-patched
bash $R/pkg-arm.sh patched full
swap_core $STOCK_CORE
header core-stock-again
bash $R/pkg-arm.sh stock-again

say "ARM 3: xen-libs and stubdom builds of the two fixes"
swap_xen $R/rpms/fix-xen-v7; swap_stubdom $R/rpms/fix-stubdom
header fix
bash $R/win-arm.sh fix
swap_xen $R/rpms/official-xen; swap_stubdom $R/rpms/official-stubdom

say "cleanup A"
restore
for q in $PVH $HVM; do qvm-check -q $q 2>/dev/null && { qvm-kill $q 2>/dev/null; qvm-remove -f $q; }; done
qvm-check -q --running $WIN 2>/dev/null && qvm-kill $WIN
rpmv > $R/logs/rpmv-after-a.txt
if diff -q $R/logs/rpmv-before-a.txt $R/logs/rpmv-after-a.txt >/dev/null; then rpmvs="same as before"; else rpmvs="DIFFERS"; diff $R/logs/rpmv-before-a.txt $R/logs/rpmv-after-a.txt; fi
header end-a
swaplog "END (part A): stock xen 4.19.6-7, stubdom 4.3.4-1 and qubes-core-dom0 4.3.53-1 installed (rpm -V $rpmvs), default_netvm $(qubes-prefs | awk '$1=="default_netvm"{print $2, $3}'), throwaway qubes kept for part B: $(qvm-ls --raw-list | grep "^$P-" | tr '\n' ' '), LOCK released (boot_id $BOOT)"
flock -u 9
trap - EXIT
echo "RUN-A-DONE $(ts)"
