#!/bin/bash
# dom0: run_all.sh while holding /root/e2e/LOCK, so that no dom0 package swap
# restarts qubesd in the middle of an arm.
set -u
B=/root/e2e/sg2test
exec 9>/root/e2e/LOCK
flock -w 3600 9 || { echo "LOCK_TIMEOUT $(date -u +%FT%TZ)"; echo "ALL_DONE (no run)"; exit 1; }
echo "$(date -u +%FT%TZ) split-gpg2-key-usage-test START: split-gpg2 key usage test arms in the throwaway qubes sg2-*, holding LOCK; no package or dom0 config change" >> /root/e2e/SWAP.log
for q in sg2-client sg2-vault-stock sg2-vault-fix sg2-tpl-stock sg2-tpl-fix; do
    qvm-shutdown -q --wait "$q" 2>/dev/null
done
qvm-ls --raw-data --fields NAME,STATE | grep '^sg2-'
bash $B/run_all.sh
echo "$(date -u +%FT%TZ) split-gpg2-key-usage-test END: test arms done, LOCK released; no package change" >> /root/e2e/SWAP.log
