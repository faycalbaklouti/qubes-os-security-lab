#!/bin/bash
# One session under the host lock for QubesOS/qubes-core-admin#1011, revised commit (council round 3 answers):
# signed stock, 4.3.53 with the commit, signed stock again. The first two arms run every step, the last one the
# two main steps.
# usage: run by queue-1011.sh under flock /root/shared/LOCK
set -u
source /root/test/lib.sh
source /root/test/lib2.sh
L=$HD/logs-session L1=$HD/logs-1011; mkdir -p $L $L1
STOCK=$HD/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
P1011=$HD/rpms/qubes-core-dom0-4.3.53-1.pr1011.fc41.noarch.rpm
restore() {
  if [ "$(rpm -q qubes-core-dom0)" != "$STOCKNVR" ]; then
    { echo "[trap] restoring stock"; swap_core $STOCK "stock restored by trap"; } >> $L/swaps.log 2>&1
  fi; }
trap restore EXIT
{ echo "session start $(ts) on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
  echo "ksm run=$(cat /sys/kernel/mm/ksm/run)"; xl info | grep -E "xen_version|xen_extra"; uname -r; cat /etc/qubes-release
  rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client libvirt-daemon-driver-libxl
  [ "$(rpm -q qubes-core-dom0)" = "$STOCKNVR" ] || { echo "NOT STOCK AT START"; exit 1; }
  rpm -K $STOCK | tail -1 | sed 's|.*/||'; sha256sum $STOCK $P1011 | sed 's|/root/shared/.*/||'
  sha256sum $HD/run-1011.sh | sed 's|/root/shared/.*/||'; } > $L/session.txt 2>&1 || exit 1
rpm -V qubes-core-dom0 > $L/rpmV.before 2>&1; echo "rc=$?" >> $L/rpmV.before
props > $L/props.before
echo "$(ts) $LANE START: #1011 revised commit (stock, +#1011 commit ac9afc58 backported, stock), qubes test-*" >> /root/shared/SWAP.log
$HD/run-1011.sh stock full > $L1/run-stock.log 2>&1
swap_core $P1011 "v4.3.53 plus the revised #1011 commit" > $L/swaps.log 2>&1 || { echo SWAP_FAILED >> $L/session.txt; exit 1; }
$HD/run-1011.sh patched full > $L1/run-patched.log 2>&1
swap_core $STOCK "signed stock again" >> $L/swaps.log 2>&1 || { echo SWAP_BACK_FAILED >> $L/session.txt; exit 1; }
$HD/run-1011.sh reverted core > $L1/run-reverted.log 2>&1
rpm -V qubes-core-dom0 > $L/rpmV.after 2>&1; echo "rc=$?" >> $L/rpmV.after
props > $L/props.after
V=same; diff -q $L/rpmV.before $L/rpmV.after >/dev/null || V=DIFFERS
P=same; diff -q $L/props.before $L/props.after >/dev/null || P=DIFFERS
echo "$(ts) $LANE SWAP END restored stock: $(rpm -q qubes-core-dom0), rpm -V output $V as before, qubes.xml property names $P as before" >> /root/shared/SWAP.log
{ echo "session end $(ts)"; rpm -q qubes-core-dom0; echo "qubesd: $(systemctl is-active qubesd), qmemman: $(systemctl is-active qubes-qmemman)"
  echo "rpm -V output compared with before: $V"; cat $L/rpmV.after
  echo "property names in qubes.xml compared with before: $P"; } >> $L/session.txt
echo SESSION_DONE >> $L/session.txt