#!/bin/bash
# sops in client B across the update: a file encrypted on the stock build,
# then decrypted and encrypted again on the fix build with the same backend
# keyring, the trust that the stock build left behind and the reset from
# the issue, and the two mixed-version cases.
set -u
cd /root/e2e/SG11398B; . ./lib.sh
header
sops_b() {
    qvm-run -q -p "$B" 'cat > ~/sops-client.sh' < scripts/sops-client.sh
    qvm-run -q -p "$B" "bash ~/sops-client.sh $*" < /dev/null
}

say "1. before the update: backend and clients on the stock build"
use_builds stock stock
TP=$(qvm-run -q -p "$B" 'cat ~/third-party.fpr')
vault_reset
echo "backend key: $OWN   third party key: $TP"
sops_b encrypt "$OWN" "$TP" before.enc.yaml
verify_b
vault_view

say "2. after the update: backend and clients on the fix build, same backend keyring"
use_builds fix fix
sops_b decrypt before.enc.yaml
sops_b encrypt "$OWN" "$TP" after.enc.yaml

say "3. the trust that sops left on the stock build is still there"
verify_b
vault_view

say "4. the reset from the issue, in the backend"
echo "\$ [backend] echo $TP:2: | gpg --import-ownertrust"
qvm-run -q -p "$V" "echo $TP:2: | gpg --batch --import-ownertrust; echo \"exit \$?\""
verify_b
vault_view

say "5. only the backend updated: backend on the fix build, clients on the stock build"
use_builds fix stock
sops_b encrypt "$OWN" "$TP" mixed-1.enc.yaml
verify_b
vault_view

say "6. only the clients updated: backend on the stock build, clients on the fix build"
use_builds stock fix
sops_b encrypt "$OWN" "$TP" mixed-2.enc.yaml
verify_b
vault_view
