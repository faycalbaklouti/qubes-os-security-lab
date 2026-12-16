#!/bin/bash
# Install the dom0 test package built from one commit: dom0-pkg.sh <fix|tests>
. /root/proof/scripts/lib.sh
{
hdr "dom0 test package: build $1"
cd $D/pkgs && rpm -Uvh --oldpackage --force qubes-split-ssh-dom0-1.1.0-1.$1.fc41.noarch.rpm 2>&1 | tail -1
rpm -q qubes-split-ssh-dom0; rpm -V qubes-split-ssh-dom0 && echo "rpm -V clean"
f=$(rpm -ql qubes-split-ssh-dom0 | grep 'splitssh/tests.py$'); sha256sum $f
echo "tests in the package: $(grep -c '    def test_' $f)"
} 2>&1 | tee $D/logs/dom0-pkg-$1.log
