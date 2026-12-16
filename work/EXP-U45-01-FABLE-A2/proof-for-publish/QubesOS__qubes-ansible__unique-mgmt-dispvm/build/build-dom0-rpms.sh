#!/bin/sh
# Builds qubes-ansible host RPMs for main and the branch with the repository's
# own spec, and downloads the shipped packages and Fedora dependencies.
# Runs inside registry.fedoraproject.org/fedora:41 with /w mounted.
set -eu
cd /w
dnf -q -y install rpm-build make git-core dnf-plugins-core >/dev/null
out=/w/rpms
mkdir -p "$out" /w/rpmbuild/SOURCES /w/rpmbuild/SPECS
for arm in main fix; do
    rev=$(cat /w/rev-$arm)
    rm -rf /w/src && git -c safe.directory='*' clone -q /w/qubes-ansible /w/src
    git -C /w/src -c advice.detachedHead=false checkout -q "$rev"
    ver=$(cat /w/src/version); rel=$(cat /w/src/rel)
    git -C /w/src -c safe.directory='*' archive --prefix="qubes-ansible-$ver/" -o "/w/rpmbuild/SOURCES/qubes-ansible-$ver.tar.gz" "$rev"
    sed -e "s/@VERSION@/$ver/" -e "s/@REL@/$rel/" \
        -e "s/@CHANGELOG@/* Tue Dec 15 2026 test build <test@localhost> - $ver-$rel\n- test build of $rev/" \
        /w/src/rpm_spec/qubes-ansible-host.spec.in > /w/rpmbuild/SPECS/qubes-ansible-host.spec
    rpmbuild -bb --quiet --define "_topdir /w/rpmbuild" --define "dist .fc41.$arm" /w/rpmbuild/SPECS/qubes-ansible-host.spec
    echo "built $arm $rev"
done
cp /w/rpmbuild/RPMS/noarch/*.rpm "$out/"
base=https://yum.qubes-os.org/r4.3/current
curl -fsS -o "$out/qubes-ansible-1.4.3-1.fc41.noarch.rpm" "$base/dom0/fc41/rpm/qubes-ansible-1.4.3-1.fc41.noarch.rpm"
mkdir -p /w/vm44
for p in qubes-ansible-1.4.3-1.fc44.noarch.rpm qubes-ansible-vm-1.4.3-1.fc44.noarch.rpm; do
    curl -fsS -o "/w/vm44/$p" "$base/vm/fc44/rpm/$p"
done
mkdir -p /w/deps41
dnf -q download --resolve --destdir /w/deps41 ansible ansible-core python3-pytest >/dev/null
dnf -q repoquery --whatprovides ansible
ls -la "$out" /w/vm44
ls /w/deps41 | wc -l
