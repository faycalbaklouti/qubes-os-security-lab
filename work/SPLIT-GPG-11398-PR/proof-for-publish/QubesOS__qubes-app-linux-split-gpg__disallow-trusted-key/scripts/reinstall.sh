#!/bin/bash
# Usage: bash reinstall.sh <patched|reverted>
# Installs the current build of one arm into its template, replacing the
# build installed before, and shows that the installed files match it.
set -eu
cd /root/e2e/SG11398; . ./lib.sh
t=$(tpl "$1")
rpm=rpms/qubes-gpg-split-2.0.89-1.sg11398$1.fc44.x86_64.rpm
sha256sum "$rpm"
qvm-start --quiet "$t"
qvm-run -q -u root -p "$t" 'cat > /tmp/split.rpm' < "$rpm"
qvm-run -q -u root -p "$t" 'rpm -Uvh --replacepkgs /tmp/split.rpm >/dev/null && rm /tmp/split.rpm && rpm -q qubes-gpg-split && rpm -V qubes-gpg-split && echo "rpm -V clean" && sha256sum /usr/lib/qubes-gpg-split/gpg-server /usr/bin/qubes-gpg-client /usr/bin/qubes-gpg-client-wrapper | cut -c1-12'
qvm-shutdown --wait --quiet "$t"
