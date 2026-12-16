#!/bin/bash
# prep-tpl.sh <template> <genuine|tampered>: make the clone URL that install.sh uses resolve to a local mirror in the
# template (qubes on this host have no internet); the resources qube that install.sh creates inherits it
T=$1; M=$2; D=/root/e2e/install-sh-test
qvm-start --skip-if-running "$T"
qvm-run -q -u root --pass-io "$T" 'rm -f /etc/gitconfig; rm -rf /opt/e2e-mirror; mkdir -p /opt/e2e-mirror' < /dev/null
qvm-run -q -u root --pass-io "$T" 'tar xzf - -C /opt/e2e-mirror' < "$D/mirrors/$M.git.tgz"
qvm-run -q -u root --pass-io "$T" "git config --system url.file:///opt/e2e-mirror/$M.git.insteadOf https://github.com/ElliotKillick/qvm-create-windows-qube && git config --system --add safe.directory '*' && cat /etc/gitconfig && git -C /opt/e2e-mirror/$M.git log -1 --format='mirror HEAD %H %s'" < /dev/null
qvm-shutdown --wait "$T"
