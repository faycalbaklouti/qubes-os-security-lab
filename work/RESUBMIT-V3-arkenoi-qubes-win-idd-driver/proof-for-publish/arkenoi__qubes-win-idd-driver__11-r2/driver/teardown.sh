#!/bin/bash
# Remove every throwaway qube, policy file and service the #11 run created (root in dom0).
set -u
P=e2e-rv3idd
exec > >(tee /root/e2e/RV3IDD/teardown.log) 2>&1
echo "=== teardown $(date -u +%FT%TZ)"
qvm-kill $P-hvm >/dev/null 2>&1
for q in c10 child shot victim mgmt hvm; do
    qvm-shutdown --wait -q $P-$q 2>/dev/null
    qvm-remove -f -q $P-$q 2>/dev/null
done
rm -f /etc/qubes/policy.d/29-win-idd-testbed.policy /etc/qubes/policy.d/10-e2e-rv3idd-win-idd-all.policy \
      /etc/qubes/policy.d/30-win-idd-windowshot.policy /etc/qubes/policy.d/29-e2e-rv3idd.policy \
      /etc/qubes-rpc/local.WinWindowShot /tmp/e2e-rv3idd-dom0win.py
echo "qubes left: $(qvm-ls --raw-list | grep -c "^$P-")"
echo "policy files left: $(ls /etc/qubes/policy.d | grep -c -E 'win-idd|e2e-rv3idd') rpc: $(ls /etc/qubes-rpc | grep -c WinWindowShot)"
