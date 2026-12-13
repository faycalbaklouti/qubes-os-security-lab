#!/bin/bash
# lane IF1: stage the test RPMs on lab host and copy them into the lab dom0
set -euo pipefail
cd /srv/e2e/if1
mkdir -p rpms
cp build/w/rpm-r43-vm-klass-dom0/RPMS/noarch/*.rpm build/w/rpm-r43-qvm-device-ls-s-filter/RPMS/noarch/*.rpm build/w/rpm-r43-vm-klass-dom0/SRPMS/*.rpm build/w/rpm-r43-qvm-device-ls-s-filter/SRPMS/*.rpm rpms/
(cd rpms && sha256sum *.rpm | tee SHA256SUMS)
./d0.sh "mkdir -p /root/completion-20261212/IF1/rpms"
for f in rpms/*.noarch.rpm; do ./d0.sh "cat > /root/completion-20261212/IF1/rpms/$(basename $f)" < $f; done
./d0.sh "cd /root/completion-20261212/IF1/rpms && sha256sum *.rpm"
