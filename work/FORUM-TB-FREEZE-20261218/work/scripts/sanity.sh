#!/bin/bash
set -u
cd /root/e2e/FORUM-TB-FREEZE-20261218
BID=$(cat /proc/sys/kernel/random/boot_id)
qvm-start e2e-tbf-gw; qvm-start e2e-tbf-dvm
sleep 20
qvm-run -u root -p --no-gui e2e-tbf-dvm 'ls -la /home/user | head; mount | grep -E " /rw | /home "; systemctl is-system-running'
qvm-shutdown --wait --timeout 120 e2e-tbf-dvm
exec 8>/root/e2e/LOCK.display
flock -w 600 8 || { echo DISPLAYLOCKFAIL; exit 3; }
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 START: sanity launch of Tor Browser in throwaway disposables from e2e-tbf-dvm (windows on :0), holding LOCK.display, no dom0 package change (boot_id $BID, KSM run=$(cat /sys/kernel/mm/ksm/run))" >> /root/e2e/SWAP.log
mkdir -p logs
python3 scripts/tbf_run.py --dvm e2e-tbf-dvm --mode normal --runs 1 --label sanity-normal --log logs/sanity.jsonl
echo "$(date -u +%FT%TZ) FORUM-TB-FREEZE-20261218 END: sanity launch done, disposables removed, LOCK.display released (boot_id $BID)" >> /root/e2e/SWAP.log
tail -1 logs/sanity.jsonl
