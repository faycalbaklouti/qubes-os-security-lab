#!/bin/bash
# lab A, second run: QubesOS/qubes-core-admin#1029 on the final tree, three arms, under /root/e2e/LOCK.
# Same steps as chainA.sh; after each arm it also counts qubesd's "unhandled exception" lines,
# because the first run's patched package raised AttributeError (is_xen) instead of refusing.
. /root/completion-20261212/RESUBMIT-CODE-core-admin/lib.sh
mkdir -p $D/logs /root/e2e
exec > >(tee -a $D/logs/chainA2.log) 2>&1
exec 9>/root/e2e/LOCK; flock 9
say "chain A2 start; lock taken"
ORIG=$(rpm -q qubes-core-dom0); ORIGNET=$(qubes-prefs default_netvm)
RUNNING=$(for q in sys-usb sys-whonix; do qvm-check -q --running $q 2>/dev/null && echo $q; done | tr '\n' ' ')
echo "original package: $ORIG; default_netvm: $ORIGNET; running system qubes stopped for memory (lab only): $RUNNING"
echo "$(ts) $LANE START lock taken for the second live run of qubes-core-admin #1029 (signed 4.3.55-1, rebuilt 4.3.55, signed 4.3.55-1 again, then $ORIG back); throwaway qubes e2e-rcca-*; default_netvm changed during the runs and restored; stopped for memory: $RUNNING" >> /root/e2e/SWAP.log
[ -n "$RUNNING" ] && qvm-shutdown --wait --timeout 300 $RUNNING
arm() {
  local since; since=$(date '+%Y-%m-%d %H:%M:%S')
  "$@"
  echo "qubesd journal during this step: $(journalctl -u qubesd --since "$since" --no-pager -o cat | grep -c 'unhandled exception') unhandled exception lines"
  journalctl -u qubesd --since "$since" --no-pager -o cat | grep -E 'unhandled exception|^[A-Za-z.]*(Error|Exception): ' | sort | uniq -c | head -8
}
bash $D/s1029.sh setup x
S=$D/rpms/qubes-core-dom0-4.3.55-1.fc41.noarch.rpm
swap $S
arm bash $D/s1029.sh repro stock
PARTS="2" arm bash $D/s1029.sh default stock
swap $D/rpms/qubes-core-dom0-4.3.55-1.rcca1029.fc41.noarch.rpm
arm bash $D/s1029.sh repro fix
arm bash $D/s1029.sh regress fix
PARTS="1 2 3" arm bash $D/s1029.sh default fix
swap $S
arm bash $D/s1029.sh repro revert
PARTS="2" arm bash $D/s1029.sh default revert
say "cleanup"
for vm in $(qvm-ls --raw-list | grep '^e2e-rcca-'); do qvm-kill $vm >/dev/null 2>&1; done; sleep 5
for vm in $(qvm-ls --raw-list | grep '^e2e-rcca-'); do qvm-remove -f $vm >/dev/null 2>&1; done
[ "$(qubes-prefs default_netvm)" = "$ORIGNET" ] || qubes-prefs default_netvm "$ORIGNET"
swap $D/rpms/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
[ -n "$RUNNING" ] && qvm-start $RUNNING
echo "package now: $(rpm -q qubes-core-dom0); default_netvm $(qubes-prefs default_netvm); qubes left: $(qvm-ls --raw-list | grep -c '^e2e-rcca-')"
echo "$(ts) $LANE END restored $(rpm -q qubes-core-dom0); rpm -V lines: $(rpm -V qubes-core-dom0 | grep -v __pycache__ | wc -l); default_netvm $(qubes-prefs default_netvm); restarted: $RUNNING; e2e-rcca qubes left: $(qvm-ls --raw-list | grep -c '^e2e-rcca-')" >> /root/e2e/SWAP.log
say "CHAIN-A2-DONE"
