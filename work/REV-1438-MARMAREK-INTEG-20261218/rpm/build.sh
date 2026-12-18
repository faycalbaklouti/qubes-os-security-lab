#!/bin/bash
# Build the qubes-core-dom0 RPM of the branch in a Fedora 41 container.
set -eu
dnf -q -y install rpm-build make python3-devel python3-setuptools python3-sphinx python3-lxml python3-libvirt python3-pyyaml systemd systemd-rpm-macros python3-docutils >/dev/null
mkdir -p /root/rpmbuild/SOURCES /root/rpmbuild/SPECS
cp /work/qubes-core-dom0-4.4.1.tar.gz /root/rpmbuild/SOURCES/
cp /work/qubes-core-dom0.spec /root/rpmbuild/SPECS/
rpmbuild -bb --nodeps /root/rpmbuild/SPECS/qubes-core-dom0.spec > /work/rpmbuild.log 2>&1 || { echo RPMBUILD_FAILED; tail -40 /work/rpmbuild.log; exit 1; }
cp /root/rpmbuild/RPMS/noarch/*.rpm /work/
tail -5 /work/rpmbuild.log
echo RPMBUILD_OK
