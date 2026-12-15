#!/bin/bash
# The arms for QubesOS/qubes-core-admin#1011 in one session under the host lock: signed stock 4.3.53, 4.3.53 with
# the commit, main, main with the commit, main again, then the signed stock package back.
# usage: flock -w 3600 /root/e2e/LOCK session-1011.sh
set -u
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib.sh
source /root/e2e/RESUBMIT-CODE-core-admin-w2a/lib2.sh
L=$HD/logs-1011; mkdir -p $L
STOCK=$HD/stock/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
BACKPORT=$HD/rpms/qubes-core-dom0-4.3.53-1.w2a1011bp.fc41.noarch.rpm
MAIN=$HD/rpms/qubes-core-dom0-4.4.1-1.w2amain.fc41.noarch.rpm
PATCHED=$HD/rpms/qubes-core-dom0-4.4.1-1.w2a1011.fc41.noarch.rpm
restore() {
  if [ "$(rpm -q qubes-core-dom0)" != "$STOCKNVR" ]; then
    { echo "[trap] restoring stock"; reset_new_props $L/props.before; swap_core $STOCK "stock restored by trap"; } >> $L/swaps.log 2>&1
  fi; }
trap restore EXIT
{ echo "session start $(ts) on $(hostname), boot_id $(cat /proc/sys/kernel/random/boot_id)"
  echo "ksm run=$(cat /sys/kernel/mm/ksm/run)"; xl info | grep -E "xen_version|xen_extra"; uname -r; cat /etc/qubes-release
  rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client libvirt-daemon-driver-libxl
  [ "$(rpm -q qubes-core-dom0)" = "$STOCKNVR" ] || { echo "NOT STOCK AT START"; exit 1; }
  rpm -K $STOCK | tail -1 | sed 's|.*/||'; sha256sum $STOCK $BACKPORT $MAIN $PATCHED | sed 's|/root/e2e/.*/||'; } > $L/session.txt 2>&1 || exit 1
rpm -V qubes-core-dom0 > $L/rpmV.before 2>&1; echo "rc=$?" >> $L/rpmV.before
props > $L/props.before
install -m 600 /var/lib/qubes/qubes.xml $HD/qubes.xml.before
echo "$(ts) $LANE START: #1011 arms (stock, 4.3.53+commit, main, main+commit, main), qubes e2e-w2a-*" >> /root/e2e/SWAP.log
$HD/run-1011.sh stock core > $L/run-stock.log 2>&1
swap_core $BACKPORT "v4.3.53 plus the #1011 commit" > $L/swaps.log 2>&1 || { echo SWAP_FAILED >> $L/session.txt; exit 1; }
$HD/run-1011.sh backport backport > $L/run-backport.log 2>&1
swap_core $MAIN "main a9419362" >> $L/swaps.log 2>&1 || { echo SWAP_FAILED >> $L/session.txt; exit 1; }
$HD/run-1011.sh main full > $L/run-main.log 2>&1
swap_core $PATCHED "main a9419362 plus the #1011 commit" >> $L/swaps.log 2>&1 || { echo SWAP_FAILED >> $L/session.txt; exit 1; }
$HD/run-1011.sh patched full > $L/run-patched.log 2>&1
swap_core $MAIN "main a9419362 again" >> $L/swaps.log 2>&1 || { echo SWAP_FAILED >> $L/session.txt; exit 1; }
$HD/run-1011.sh reverted core > $L/run-reverted.log 2>&1
reset_new_props $L/props.before >> $L/swaps.log 2>&1
swap_core $STOCK "signed stock again" >> $L/swaps.log 2>&1 || { echo SWAP_BACK_FAILED >> $L/session.txt; exit 1; }
rpm -V qubes-core-dom0 > $L/rpmV.after 2>&1; echo "rc=$?" >> $L/rpmV.after
props > $L/props.after
V=same; diff -q $L/rpmV.before $L/rpmV.after >/dev/null || V=DIFFERS
P=same; diff -q $L/props.before $L/props.after >/dev/null || P=DIFFERS
echo "$(ts) $LANE SWAP END restored stock: $(rpm -q qubes-core-dom0), rpm -V output $V as before, qubes.xml property names $P as before" >> /root/e2e/SWAP.log
{ echo "session end $(ts)"; rpm -q qubes-core-dom0; echo "qubesd: $(systemctl is-active qubesd), qmemman: $(systemctl is-active qubes-qmemman)"
  echo "rpm -V output compared with before: $V"; cat $L/rpmV.after
  echo "property names in qubes.xml compared with before: $P"; } >> $L/session.txt
echo SESSION_DONE >> $L/session.txt
