#!/bin/bash
# dom0: remove everything setup.sh created (AppVMs first, then their templates).
set -u
for v in sg2-vault-stock sg2-vault-fix sg2-client sg2-tpl-fix sg2-tpl-stock; do
    qvm-check -q "$v" 2>/dev/null && { qvm-shutdown -q --wait "$v" 2>/dev/null || qvm-kill "$v" 2>/dev/null; qvm-remove -f "$v"; }
done
rm -f /etc/qubes/policy.d/30-sg2test.policy
rm -rf /root/e2e/sg2test/rpms
left=$(qvm-ls --raw-list | grep -c '^sg2-')
echo "$(date -u +%FT%TZ) split-gpg2-key-usage-test NOTE END: left on the host: ${left} sg2-* qubes, policy file 30-sg2test.policy removed, test RPMs removed (logs kept in /root/e2e/sg2test/log*); no package change" >> /root/e2e/SWAP.log
tail -1 /root/e2e/SWAP.log
