#!/bin/bash
# Patched backend: a compromised client does not have to use the patched
# qubes-gpg-client. Client A runs the unpatched 2.0.89 client binary (taken
# from the main build) so only the backend's check stands in the way.
set -u
cd /root/e2e/K1a/sg; . ./lib.sh
say "PHASE patched backend, client A uses an unpatched client binary"
qvm-run -q -p $V 'rpm -q qubes-gpg-split'
vault_reset >/dev/null 2>&1; autoaccept
qvm-run -q -u root -p $A 'cd /tmp && rm -rf stockrpm && mkdir stockrpm && cd stockrpm && rpm2cpio /root/k1a/out44/qubes-gpg-split-2.0.89-1.e2estock.fc44.x86_64.rpm | cpio -idm 2>/dev/null && install -m755 usr/bin/qubes-gpg-client /usr/local/bin/qubes-gpg-client-unpatched && sha256sum /usr/bin/qubes-gpg-client /usr/local/bin/qubes-gpg-client-unpatched | cut -c1-16'
verify_b
echo "\$ [client A] qubes-gpg-client-unpatched --trusted-key $TP -k >/dev/null; echo \$?"
qvm-run -q -p $A "qubes-gpg-client-unpatched --trusted-key $TP -k >/dev/null; echo \"exit \$?\""
verify_b
echo "corrected check:"; qvm-run -q -p $V 'bash -s' < selfcheck.sh; echo "(end of output)"
qvm-run -q -u root -p $A 'rm -f /usr/local/bin/qubes-gpg-client-unpatched'
