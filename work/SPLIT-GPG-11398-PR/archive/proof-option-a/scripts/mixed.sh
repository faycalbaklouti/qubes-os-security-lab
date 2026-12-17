#!/bin/bash
# Mixed versions: sops in client B, once with an updated backend and a client
# still on the stock build, once the other way round.
set -u
cd /root/e2e/SG11398; . ./lib.sh
header
TP=$(qvm-run -q -p "$B" 'cat ~/third-party.fpr')
for pair in "patched stock" "stock patched"; do
    set -- $pair
    say "backend on the $1 build, clients on the $2 build"
    use_builds "$1" "$2"
    vault_reset
    qvm-run -q -p "$B" 'cat > ~/sops-check.sh' < scripts/sops-check.sh
    qvm-run -q -p "$B" "bash ~/sops-check.sh $OWN $TP" < /dev/null
    verify_b
    vault_view
done
