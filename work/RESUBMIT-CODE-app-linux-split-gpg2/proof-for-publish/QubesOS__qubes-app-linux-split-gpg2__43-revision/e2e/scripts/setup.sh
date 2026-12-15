#!/bin/bash
# dom0: create the throwaway qubes for the split-gpg2 key usage test.
# fedora-44-xfce on this host has no split-gpg2, so both templates are clones:
# sg2-tpl-stock:   official signed split-gpg2 1.1.16 from the r4.3 current repository
# sg2-tpl-fix:     the package under test (install.sh)
# sg2-vault-stock: vault on sg2-tpl-stock
# sg2-vault-fix:   vault on sg2-tpl-fix
# sg2-client:      client on sg2-tpl-stock with the split-gpg2-client service
set -eu
B=/root/e2e/sg2test
echo 'qubes.Gpg2 * @tag:sg2test @tag:sg2test allow' > /etc/qubes/policy.d/30-sg2test.policy
for v in sg2-vault-stock sg2-vault-fix sg2-client sg2-tpl-stock sg2-tpl-fix; do
    qvm-check -q "$v" 2>/dev/null && { qvm-shutdown -q --wait "$v" 2>/dev/null || true; qvm-remove -f "$v"; }
done
qvm-clone -q fedora-44-xfce sg2-tpl-stock
qvm-clone -q fedora-44-xfce sg2-tpl-fix
bash $B/install.sh sg2-tpl-stock $B/rpms/split-gpg2-1.1.16-1.fc44.noarch.rpm
qvm-create -q -C AppVM -t sg2-tpl-stock -l red --prop netvm= sg2-vault-stock
qvm-create -q -C AppVM -t sg2-tpl-fix -l red --prop netvm= sg2-vault-fix
qvm-create -q -C AppVM -t sg2-tpl-stock -l red --prop netvm= sg2-client
qvm-service sg2-client split-gpg2-client on
for v in sg2-vault-stock sg2-vault-fix sg2-client; do qvm-tags "$v" add sg2test; done
