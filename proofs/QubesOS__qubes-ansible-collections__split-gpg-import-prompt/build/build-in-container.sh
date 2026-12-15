#!/bin/bash
set -euo pipefail
tarball=$1
dist=$2
dnf -y -q install rpm-build make tar gzip >/dev/null
top=/work/rpmbuild-$dist
mkdir -p $top/SOURCES $top/SPECS
cp /work/$tarball $top/SOURCES/qubes-ansible-setup-0.2.0.tar.gz
cp /work/qubes-ansible-setup.spec $top/SPECS/
rpmbuild --define "_topdir $top" --define "dist $dist" -bb $top/SPECS/qubes-ansible-setup.spec 2>&1 | tail -5
cat /etc/fedora-release; rpm -q rpm-build
find $top/RPMS -name '*.rpm' -exec sha256sum {} \;
