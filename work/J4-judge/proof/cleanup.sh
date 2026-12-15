#!/bin/bash
# J4 cleanup: removes only the three throwaway qubes this lane created.
for q in e2e-j4-client e2e-j4-vault e2e-j4-tpl; do
  qvm-check -q $q 2>/dev/null || continue
  timeout 120 qvm-shutdown --wait $q 2>/dev/null || timeout 60 qvm-kill $q 2>/dev/null
done
for q in e2e-j4-client e2e-j4-vault e2e-j4-tpl; do qvm-check -q $q 2>/dev/null && timeout 300 qvm-remove -f $q; done
rm -f /etc/qubes/policy.d/30-e2e-j4-split-ssh.policy
echo "remaining e2e-j4 qubes: $(qvm-ls --raw-list | grep -c '^e2e-j4'); remaining LVs: $(lvs --noheadings -o lv_name qubes_dom0 | grep -c 'e2e-j4')"
