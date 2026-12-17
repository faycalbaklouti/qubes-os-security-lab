#!/bin/bash
# Runs inside a Qubes disposable: installs sequoia-sqv from Fedora's RPM
# (copied in, the disposable has no network), then checks Gentoo's real
# Portage snapshot signature with the new key file, and a copy with one byte
# changed.
set -u
cd /tmp/p
echo "### $(cat /etc/fedora-release), qube $(qubesdb-read /name 2>/dev/null), Qubes agent $(rpm -q qubes-core-agent)"
sudo dnf install -q -y --disablerepo='*' ./sequoia-sqv-*.rpm > /tmp/install.log 2>&1
echo "### install exit code: $?"
rpm -q sequoia-sqv
sqv --version
echo "### real Portage snapshot signature"
sqv --keyring gentoo-release.asc.20260125 -- portage-20261215.tar.bz2.gpgsig portage-20261215.tar.bz2
echo "rc=$?"
cp portage-20261215.tar.bz2 tampered.tar.bz2
python3 -c 'import sys; f = open(sys.argv[1], "r+b"); f.seek(30000000); b = f.read(1)[0]; f.seek(30000000); f.write(bytes([b ^ 0xFF])); print("flipped byte 30000000")' tampered.tar.bz2
echo "### the same signature over the copy with one byte changed"
sqv --keyring gentoo-release.asc.20260125 -- portage-20261215.tar.bz2.gpgsig tampered.tar.bz2
echo "rc=$?"
