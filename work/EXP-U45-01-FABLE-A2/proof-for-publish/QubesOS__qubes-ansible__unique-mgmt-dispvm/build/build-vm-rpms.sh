#!/bin/sh
# Builds the qubes-ansible VM-side RPMs (rpm_spec/qubes-ansible.spec.in) for
# main and the fix. Runs inside registry.fedoraproject.org/fedora:44 with /w mounted.
set -eu
cd /w
dnf -q -y install rpm-build make git-core >/dev/null
mkdir -p /w/rpms44 /w/rpmbuild44/SOURCES /w/rpmbuild44/SPECS
for arm in main fix; do
    rev=$(cat /w/rev-$arm)
    rm -rf /w/src44 && git -c safe.directory='*' clone -q /w/qubes-ansible /w/src44
    git -C /w/src44 -c advice.detachedHead=false checkout -q "$rev"
    ver=$(cat /w/src44/version); rel=$(cat /w/src44/rel)
    git -C /w/src44 -c safe.directory='*' archive --prefix="qubes-ansible-$ver/" -o "/w/rpmbuild44/SOURCES/qubes-ansible-$ver.tar.gz" "$rev"
    sed -e "s/@VERSION@/$ver/" -e "s/@REL@/$rel/" \
        -e "s/@CHANGELOG@/* Tue Dec 15 2026 test build <test@localhost> - $ver-$rel\n- test build of $rev/" \
        /w/src44/rpm_spec/qubes-ansible.spec.in > /w/rpmbuild44/SPECS/qubes-ansible.spec
    rpmbuild -bb --quiet --define "_topdir /w/rpmbuild44" --define "dist .fc44.$arm" /w/rpmbuild44/SPECS/qubes-ansible.spec
    echo "built $arm $rev"
done
cp /w/rpmbuild44/RPMS/noarch/qubes-ansible-admin-*.rpm /w/rpms44/
ls -la /w/rpms44
