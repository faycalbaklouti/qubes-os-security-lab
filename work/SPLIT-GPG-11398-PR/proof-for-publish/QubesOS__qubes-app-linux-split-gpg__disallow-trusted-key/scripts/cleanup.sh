#!/bin/bash
# Undo setup.sh: the three qubes, the three templates and the policy file.
set -u
cd /root/e2e/SG11398; . ./lib.sh
qvm-shutdown --wait --quiet "$V" "$A" "$B" 2>/dev/null
for q in "$V" "$A" "$B" "$(tpl stock)" "$(tpl patched)" "$(tpl reverted)"; do
    qvm-shutdown --wait --quiet "$q" 2>/dev/null
    qvm-remove -f "$q"
done
rm -f /etc/qubes/policy.d/29-e2e-sg11398.policy
echo "left: $(qvm-ls --raw-list | grep -c '^e2e-sg11398') qubes, policy file: $(ls /etc/qubes/policy.d/29-e2e-sg11398.policy 2>/dev/null | wc -l), test-inst qubes: $(qvm-ls --raw-list | grep -c '^test-inst-')"
