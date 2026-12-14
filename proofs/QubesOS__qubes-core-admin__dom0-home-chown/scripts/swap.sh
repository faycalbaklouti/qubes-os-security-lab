#!/bin/bash
# swap.sh fix|stock : install the rebuilt 4.3.53+fix package or the signed stock 4.3.53 package
D=/root/test-8867
ts() { date -u +%FT%T.%3NZ; }
run() { echo "### $(ts) \$ $*"; "$@"; local rc=$?; echo "### exit=$rc"; return $rc; }
FIX=$D/qubes-core-dom0-4.3.53-1.fix8867.fc41.noarch.rpm
STOCK=$D/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
mkdir -p /root/e2e
exec 9>/root/e2e/LOCK; flock 9
echo "===== swap $1 $(ts) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
run sha256sum $FIX $STOCK
run rpm -K $STOCK
run rpm -q qubes-core-dom0
case "$1" in
fix)
  echo "$(date -u +%FT%TZ) test-8867 START qubes-core-dom0 4.3.53-1.fc41 -> 4.3.53-1.fix8867.fc41 (QubesOS/qubes-issues#8867 test; revert to the signed stock package)" >> /root/e2e/SWAP.log
  run rpm -Uvh $FIX ;;
stock)
  run rpm -Uvh --oldpackage $STOCK
  echo "$(date -u +%FT%TZ) test-8867 END qubes-core-dom0 back to $(rpm -q qubes-core-dom0)" >> /root/e2e/SWAP.log ;;
*) echo "usage: swap.sh fix|stock"; exit 2 ;;
esac
run rpm -q qubes-core-dom0
run sh -c 'rpm -V qubes-core-dom0; echo rpm-V-exit=$?'
run sha256sum /usr/lib/python3.13/site-packages/qubes/backup.py
run python3 -c 'import qubes.backup, inspect; print("Backup.get_files_to_backup runs chown:", "chown" in inspect.getsource(qubes.backup.Backup.get_files_to_backup))'
run systemctl restart qubesd
sleep 3
run systemctl is-active qubesd
run tail -3 /root/e2e/SWAP.log
