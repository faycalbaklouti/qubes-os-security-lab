#!/bin/bash
# lab B, second run, under /root/e2e/LOCK: what the first run left open for QubesOS/qubes-core-admin#1000
# and #1032. #1032: the reverted arm of the issue's restore (in run 1 it stopped with "No such domain:
# 'disp-backup-restore'") and a normal paranoid restore with the patched package. #1000: the
# temporary-rule check without a qubesd restart, and the default-rules disposable with the patched package.
. /root/completion-20261212/RESUBMIT-CODE-core-admin/lib.sh
mkdir -p $D/logs /root/e2e
exec > >(tee -a $D/logs/chainB2.log) 2>&1
exec 9>/root/e2e/LOCK; flock 9
say "chain B2 start; lock taken"
ORIG=$(rpm -q qubes-core-dom0)
RUNNING=$(for q in sys-usb sys-whonix; do qvm-check -q --running $q 2>/dev/null && echo $q; done | tr '\n' ' ')
echo "original package: $ORIG; running system qubes stopped for memory (lab only): $RUNNING"
echo "$(ts) $LANE START lock taken for the second live run of qubes-core-admin #1000 and #1032 (signed 4.3.55-1, two rebuilt 4.3.55 packages, then $ORIG back); throwaway qubes e2e-rcca-*; stopped for memory: $RUNNING" >> /root/e2e/SWAP.log
[ -n "$RUNNING" ] && qvm-shutdown --wait --timeout 300 $RUNNING
S=$D/rpms/qubes-core-dom0-4.3.55-1.fc41.noarch.rpm
swap $S
bash $D/s1032.sh reverted2
bash $D/s1000x.sh stock
swap $D/rpms/qubes-core-dom0-4.3.55-1.rcca1032.fc41.noarch.rpm
bash $D/s1032n.sh patched
swap $D/rpms/qubes-core-dom0-4.3.55-1.rcca1000.fc41.noarch.rpm
bash $D/s1000x.sh patched
say "cleanup"
for vm in $(qvm-ls --raw-list | grep -E '^e2e-rcca-|^disp-backup-restore$'); do qvm-kill $vm >/dev/null 2>&1; done; sleep 5
for vm in $(qvm-ls --raw-list | grep -E '^e2e-rcca-|^disp-backup-restore$'); do qvm-remove -f $vm >/dev/null 2>&1; done
echo "qubes left: $(qvm-ls --raw-list | grep -c -E '^e2e-rcca-|^disp-backup-restore$'); qubes with a backup-restore-* tag: [$(qvm-ls --raw-data -O name,tags | grep backup-restore- | cut -d'|' -f1 | tr '\n' ' ')]"
swap $D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
[ -n "$RUNNING" ] && qvm-start $RUNNING
echo "package now: $(rpm -q qubes-core-dom0); rpm -V lines outside __pycache__: $(rpm -V qubes-core-dom0 | grep -v __pycache__ | wc -l)"
echo "$(ts) $LANE END restored $(rpm -q qubes-core-dom0); rpm -V lines: $(rpm -V qubes-core-dom0 | grep -v __pycache__ | wc -l); restarted: $RUNNING; e2e-rcca qubes left: $(qvm-ls --raw-list | grep -c '^e2e-rcca-')" >> /root/e2e/SWAP.log
say "CHAIN-B2-DONE"
