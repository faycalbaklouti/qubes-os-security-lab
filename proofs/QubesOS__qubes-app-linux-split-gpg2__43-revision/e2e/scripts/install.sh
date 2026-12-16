#!/bin/bash
# dom0: install one split-gpg2 RPM into a test template. usage: install.sh <template> <rpm>
set -eu
t=$1
for q in sg2-vault-stock sg2-vault-fix sg2-client; do
    qvm-check -q --running "$q" 2>/dev/null && qvm-shutdown -q --wait "$q"
done
qvm-start -q "$t"
qvm-run -q -u root --pass-io "$t" 'cat > /tmp/sg2.rpm' < "$2"
echo "== install $(basename "$2") into $t, $(date -u +%FT%TZ)"
qvm-run -q -u root --pass-io "$t" 'rpm -K /tmp/sg2.rpm; rpm -Uvh --oldpackage --replacepkgs /tmp/sg2.rpm 2>&1 | tail -2; rpm -q split-gpg2; sha256sum /usr/lib/python3*/site-packages/splitgpg2/__init__.py | cut -c1-16'
qvm-shutdown -q --wait "$t"
