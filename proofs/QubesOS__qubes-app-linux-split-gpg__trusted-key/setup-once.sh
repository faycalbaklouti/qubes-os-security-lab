#!/bin/bash
# One-time setup in dom0 for the split-gpg end-to-end test (throwaway qubes).
set -eu
D=/root/e2e/K1a; V=e2e-k1a-vault; A=e2e-k1a-gpga; B=e2e-k1a-gpgb
cat > /etc/qubes/policy.d/29-e2e-k1a.policy <<P
# K1a end-to-end tests (throwaway qubes); removed after the test
qubes.Gpg * $A @default allow target=$V
qubes.Gpg * $B @default allow target=$V
qubes.Gpg * $A $V allow
qubes.Gpg * $B $V allow
P
for q in $V $A $B; do qvm-start -q --skip-if-running $q; done
for q in $A $B; do qvm-run -q -u root -p $q "echo $V > /rw/config/gpg-split-domain"; done
# third party key lives only in client B's own local keyring (~/tp); it signs a message
qvm-run -q -p $B 'bash -s' <<'S'
set -e
rm -rf ~/tp; mkdir -m 700 ~/tp
gpg --homedir ~/tp --batch --passphrase '' --quick-gen-key 'Third Party <third@e2e.test>' default default never 2>/dev/null
echo "release v1.0 is good" | gpg --homedir ~/tp --batch --clearsign > ~/signed-by-third-party.asc
gpg --homedir ~/tp --armor --export third@e2e.test > ~/third-party.pub
gpg --homedir ~/tp --with-colons --list-keys third@e2e.test | awk -F: '$1=="fpr"{print $10; exit}' > ~/third-party.fpr
cat ~/third-party.fpr
S
qvm-run -q -u root -p $A 'cat > /usr/local/bin/sops && chmod 755 /usr/local/bin/sops' < $D/sops
qvm-run -q -p $A 'sops --version 2>&1 | head -1'
