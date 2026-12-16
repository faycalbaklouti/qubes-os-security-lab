#!/bin/bash
# Runs run_e2e.sh under /root/e2e/LOCK and writes START and END lines in
# /root/e2e/SWAP.log. The lock fd is closed for run_e2e.sh, so nothing it
# starts keeps the lock.
E=/root/e2e/RV3C546
LANE=RESUBMIT-V3-core-admin-client
note() { echo "$(date -u +%FT%TZ) $LANE $*" >> /root/e2e/SWAP.log; }
exec 9>>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK-TIMEOUT $(date -u +%FT%TZ)"; exit 1; }
echo "LOCKED $(date -u +%FT%TZ)"
note "START: QubesOS/qubes-core-admin-client#546 live run; qubes-core-admin-client and python3-qubesadmin 4.3.36-1.rv3c546 (release4.3 plus the fix) installed for one arm, then the signed stock 4.3.36-1 RPMs reinstalled; throwaway templates rv3c546-*; scratch files in /home/user/rv3c546 (boot_id $(cat /proc/sys/kernel/random/boot_id))"
bash "$E/run_e2e.sh" > "$E/run.log" 2>&1 9>&-
rc=$?
left=$(qvm-ls --raw-list | grep '^rv3c546-' | tr '\n' ' ')
rpmv=$(rpm -V qubes-core-admin-client python3-qubesadmin >/dev/null 2>&1 && echo clean || echo NOT-clean)
note "END: run_e2e.sh exit $rc; $(rpm -q qubes-core-admin-client python3-qubesadmin | tr '\n' ' ')rpm -V $rpmv; rv3c546 qubes left: ${left:-none}"
echo "E2E-DONE rc=$rc rpmV=$rpmv left=${left:-none} $(date -u +%FT%TZ)"
