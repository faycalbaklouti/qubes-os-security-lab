#!/bin/bash
# lab B: live runs for QubesOS/qubes-core-admin#1000 and #1032, three arms each, under /root/e2e/LOCK
. /root/completion-20261212/RESUBMIT-CODE-core-admin/lib.sh
mkdir -p $D/logs /root/e2e
exec > >(tee -a $D/logs/chainB.log) 2>&1
exec 9>/root/e2e/LOCK; flock 9
say "chain B start; lock taken"
ORIG=$(rpm -q qubes-core-dom0); echo "original package: $ORIG"
echo "$(ts) $LANE START lock taken for the live runs of qubes-core-admin #1000 and #1032 (signed 4.3.55-1, two rebuilt 4.3.55 packages, signed 4.3.55-1 again, then $ORIG back); throwaway qubes e2e-rcca-*" >> /root/e2e/SWAP.log
S=$D/rpms/qubes-core-dom0-4.3.55-1.fc41.noarch.rpm
swap $S
bash $D/s1000.sh stock
bash $D/s1032.sh stock
swap $D/rpms/qubes-core-dom0-4.3.55-1.rcca1000.fc41.noarch.rpm
bash $D/s1000.sh patched
swap $D/rpms/qubes-core-dom0-4.3.55-1.rcca1032.fc41.noarch.rpm
bash $D/s1032.sh patched
swap $S
bash $D/s1000.sh reverted
bash $D/s1032.sh reverted
say "cleanup"
for vm in $(qvm-ls --raw-list | grep '^e2e-rcca-'); do qvm-kill $vm >/dev/null 2>&1; done; sleep 5
for vm in $(qvm-ls --raw-list | grep '^e2e-rcca-'); do qvm-remove -f $vm >/dev/null 2>&1; done
echo "qubes left: $(qvm-ls --raw-list | grep -c '^e2e-rcca-')"
swap $D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
echo "package now: $(rpm -q qubes-core-dom0); rpm -V lines outside __pycache__: $(rpm -V qubes-core-dom0 | grep -v __pycache__ | wc -l)"
echo "$(ts) $LANE END restored $(rpm -q qubes-core-dom0); rpm -V lines: $(rpm -V qubes-core-dom0 | grep -v __pycache__ | wc -l); e2e-rcca qubes left: $(qvm-ls --raw-list | grep -c '^e2e-rcca-')" >> /root/e2e/SWAP.log
say "CHAIN-B-DONE"
