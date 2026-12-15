#!/bin/bash
. /root/e2e/w2c/lib.sh
exec > >(tee -a $D/logs/99-cleanup.log) 2>&1
hdr
for q in $F $SRC $OK $BIG $DEST $B; do quiet qvm-kill $q; done
sleep 3
for q in $F $SRC $OK $BIG $DEST $B; do r qvm-remove -f $q; done
r qvm-pool remove e2e-w2c-pool
r rm -rf /var/tmp/e2e-w2c-pool
rm -f $PASS
rm -rf $D/dom0-bk $D/rpms
echo "qubes of this run left: [$(qvm-ls --raw-list | grep -c '^e2e-w2c-')]"
echo "pools: [$(qvm-pool list | awk 'NR>1{print $1}' | tr '\n' ' ')]"
echo "backup profiles left by qvm-backup: [$(ls /etc/qubes/backup/ 2>/dev/null | grep -c backup-run)]"
echo "chunk files left in /tmp: [$(find /tmp -maxdepth 3 -name '*.enc' 2>/dev/null | wc -l)]; /tmp used: $(df -h /tmp | awk 'NR==2{print $3}')"
r rpm -q qubes-core-dom0
rpm -V qubes-core-dom0; echo "[rpm -V exit $?]"
r systemctl is-active qubesd
echo CLEANUP-DONE
