#!/bin/bash
# The three arms for QubesOS/qubes-core-admin#997 in one session under the host lock:
# signed stock package, the build with the commit, signed stock package again.
# usage: flock /root/e2e/LOCK session-997.sh <patched rpm> <stock rpm>
set -u
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
PATCHED=$1 STOCK=$2 L=$HD/logs-997
STOCKNVR=qubes-core-dom0-4.3.53-1.fc41.noarch
mkdir -p $L
restore() { if [ "$(rpm -q qubes-core-dom0)" != "$STOCKNVR" ]; then echo "[trap] restoring stock"; $HD/swap.sh $STOCK "stock restored by trap" >> $L/swaps.log 2>&1; fi
  rm -f /etc/qubes/policy.d/30-e2e-w2a-udp.policy /etc/qubes/policy.d/95-e2e-w2a-wildcard.policy; }
trap restore EXIT
{ echo "session start $(ts) on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
  echo "ksm run=$(cat /sys/kernel/mm/ksm/run)"; xl info | grep -E "xen_version|xen_extra"; uname -r
  rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client
  [ "$(rpm -q qubes-core-dom0)" = "$STOCKNVR" ] || { echo "NOT STOCK AT START"; exit 1; }
  rpm -K $STOCK | tail -1; sha256sum $STOCK $PATCHED; } > $L/session.txt 2>&1 || exit 1
rpm -V qubes-core-dom0 > $L/rpmV.before 2>&1; echo "rc=$?" >> $L/rpmV.before
echo "$(ts) $LANE START: #997 three arms, qubes e2e-w2a-uc e2e-w2a-us" >> /root/e2e/SWAP.log
$HD/run-997.sh stock > $L/run-stock.log 2>&1
$HD/swap.sh $PATCHED "v4.3.53 plus the #997 commit" > $L/swaps.log 2>&1 || { echo SWAP_FAILED >> $L/session.txt; exit 1; }
$HD/run-997.sh patched > $L/run-patched.log 2>&1
$HD/swap.sh $STOCK "signed stock again" >> $L/swaps.log 2>&1 || { echo SWAP_BACK_FAILED >> $L/session.txt; exit 1; }
$HD/run-997.sh reverted > $L/run-reverted.log 2>&1
rpm -V qubes-core-dom0 > $L/rpmV.after 2>&1; echo "rc=$?" >> $L/rpmV.after
V=clean; diff -q $L/rpmV.before $L/rpmV.after >/dev/null || V=DIFFERS
echo "$(ts) $LANE SWAP END restored stock: $(rpm -q qubes-core-dom0) 90-default.policy sha256=$(sha256sum /etc/qubes/policy.d/90-default.policy | cut -c1-16) rpm-V=$V" >> /root/e2e/SWAP.log
{ echo "session end $(ts)"; rpm -q qubes-core-dom0; echo "rpm -V same as before: $V"; ls /etc/qubes/policy.d/ | grep -c e2e-w2a | sed 's/^/policy files of this lane left: /'; } >> $L/session.txt
echo SESSION_DONE >> $L/session.txt
