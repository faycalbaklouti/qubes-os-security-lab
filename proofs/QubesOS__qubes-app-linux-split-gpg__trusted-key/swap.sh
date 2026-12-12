#!/bin/bash
# install a qubes-gpg-split build in the throwaway template and restart the test qubes
set -eu
R=$1
qvm-shutdown --wait e2e-k1a-vault e2e-k1a-gpga e2e-k1a-gpgb 2>/dev/null || true
qvm-run -q -u root -p e2e-k1a-tpl "dnf -y -q --disablerepo='*' install --nogpgcheck /root/k1a/out44/$R 2>&1 | tail -1; rpm -q qubes-gpg-split"
qvm-shutdown --wait e2e-k1a-tpl
for q in e2e-k1a-vault e2e-k1a-gpga e2e-k1a-gpgb; do qvm-start -q $q; done
