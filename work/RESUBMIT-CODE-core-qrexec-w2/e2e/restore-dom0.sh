#!/bin/bash
set -u
D=/root/e2e/rcqw2; P=e2e-rcqw2; LANE=RESUBMIT-CODE-core-qrexec-w2; BOOT=$(cat /proc/sys/kernel/random/boot_id)
PKGS="qubes-core-qrexec qubes-core-qrexec-libs qubes-core-qrexec-dom0"
note() { echo "$(date -u +%FT%TZ) $LANE $* (boot_id $BOOT)" >> /root/e2e/SWAP.log; }
exec 9> /root/e2e/LOCK; flock -w 600 9 || { echo "LOCK busy"; exit 1; }
echo "before: $(rpm -q $PKGS | tr '\n' ' ')"
grep "$LANE" /root/e2e/SWAP.log | tail -n 3
rpm -Uvh --oldpackage --noscripts --notriggers $D/rpms/stock/qubes-core-qrexec-4*.rpm $D/rpms/stock/qubes-core-qrexec-libs-4*.rpm $D/rpms/stock/qubes-core-qrexec-dom0-4*.rpm > /dev/null
v=$(rpm -V $PKGS | tr '\n' ';')
echo "after: $(rpm -q $PKGS | tr '\n' ' ') rpm -V: ${v:-clean}; SIGMD5 $(rpm -q --qf '%{SIGMD5} ' $PKGS)"
note "SWAP END restored after an interrupted run (the test script was stopped while $P-p256 was starting with the #256 build installed): $(rpm -q $PKGS | tr '\n' ' ') rpm-V=${v:-clean}"
flock -u 9
for v in $(qvm-ls --raw-list | grep "^$P-"); do qvm-kill "$v" > /dev/null 2>&1; done
sleep 3
for v in $(qvm-ls --raw-list | grep "^$P-"); do qvm-remove -f "$v" > /dev/null 2>&1 || echo "remove $v failed"; done
rm -f /etc/qubes/policy.d/30-$P.policy /etc/qubes/policy.d/60-registered-arguments.policy; rm -rf $D/ns.*
echo "qubes left: $(qvm-ls --raw-list | grep -c "^$P-"); policy.d: $(ls /etc/qubes/policy.d | tr '\n' ' ')"
note "NOTE END: run stopped early because new qubes did not start on this lab (qrexec agent not connecting within 120 s); $P-* qubes left: $(qvm-ls --raw-list | grep -c "^$P-"); 30-$P.policy removed"
grep "$LANE" /root/e2e/SWAP.log | tail -n 6
echo RESTORE-DONE
