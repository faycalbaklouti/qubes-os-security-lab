#!/bin/bash
# dom0: every arm of the split-gpg2 key usage test, in order.
# stock: official 1.1.16 (server code = main); fix: build of the revision;
# reverted: official 1.1.16 installed again into the fix template.
set -u
B=/root/e2e/sg2test
cd $B
echo "== run_all start $(date -u +%FT%TZ), boot_id $(cat /proc/sys/kernel/random/boot_id)"
bash $B/install.sh sg2-tpl-fix $B/rpms/split-gpg2-1.1.17-1.fc44.rsg2pr43b.noarch.rpm > log/install-fix.log 2>&1
bash $B/arm.sh stock sg2-vault-stock > log/arm-stock.log 2>&1
bash $B/arm.sh fix sg2-vault-fix > log/arm-fix.log 2>&1
bash $B/install.sh sg2-tpl-fix $B/rpms/split-gpg2-1.1.16-1.fc44.noarch.rpm > log/install-revert.log 2>&1
bash $B/arm.sh reverted sg2-vault-fix > log/arm-reverted.log 2>&1
for q in sg2-client sg2-vault-stock sg2-vault-fix; do qvm-shutdown -q --wait $q 2>/dev/null; done
echo "ALL_DONE $(date -u +%FT%TZ)"
