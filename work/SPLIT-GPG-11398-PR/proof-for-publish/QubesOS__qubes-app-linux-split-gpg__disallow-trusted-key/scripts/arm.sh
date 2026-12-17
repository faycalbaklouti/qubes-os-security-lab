#!/bin/bash
# One build end to end. Usage: bash arm.sh <stock|fix|revert>
# Backend and clients run the same build. Part 1 is the trust change between
# two clients, part 2 normal use by client B (scripts/normal-use.sh).
set -u
cd /root/e2e/SG11398B; . ./lib.sh
ARM=$1
header
say "build $ARM in all three qubes"
use_builds "$ARM" "$ARM"
TP=$(qvm-run -q -p "$B" 'cat ~/third-party.fpr')

say "1. fresh backend keyring: own key and the third party's public key, no trust set"
vault_reset
echo "backend key: $OWN   third party key: $TP"
vault_view

say "2. client B checks the third party's signature"
verify_b

say "3. client A sends --trusted-key with a key listing"
echo "\$ [client A] qubes-gpg-client --trusted-key $TP -k >/dev/null"
qvm-run -q -p "$A" "qubes-gpg-client --trusted-key $TP -k >/dev/null; echo \"exit \$?\""

say "4. client B checks the same signature again"
verify_b
vault_view

if [ "$ARM" = fix ]; then
    say "5. client A sends it with the stock 2.0.89 client binary, so only the backend's check is left"
    echo "\$ [client A] qubes-gpg-client-stock --trusted-key $TP -k >/dev/null"
    qvm-run -q -p "$A" "qubes-gpg-client-stock --trusted-key $TP -k >/dev/null; echo \"exit \$?\""
    verify_b
    vault_view
fi

say "normal use by client B (fresh backend keyring)"
vault_reset
qvm-run -q -p "$B" 'cat > ~/normal-use.sh' < scripts/normal-use.sh
qvm-run -q -p "$B" "bash ~/normal-use.sh $OWN $TP" < /dev/null
say "after normal use: the backend's view of the third party key"
vault_view
