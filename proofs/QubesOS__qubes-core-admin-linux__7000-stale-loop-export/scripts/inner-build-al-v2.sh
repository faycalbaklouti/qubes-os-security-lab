#!/bin/bash
set -euo pipefail
dnf -q -y install rpm-build gcc make git python3-devel python3-setuptools systemd-rpm-macros pandoc cpio >/dev/null 2>&1
rpm --import /work/keys/qubes-release-4.3-signing-key.asc
printf '[q]\nname=q\nbaseurl=https://yum.qubes-os.org/r4.3/current/dom0/fc41/\nenabled=1\ngpgcheck=1\ngpgkey=file:///work/keys/qubes-release-4.3-signing-key.asc\n' > /etc/yum.repos.d/q.repo
dnf -q -y install qubes-utils-devel >/dev/null 2>&1
git config --global --add safe.directory '*'
src=/work/work/al-v2
ref=fix/7000-detached-loop
specin=rpm_spec/core-dom0-linux.spec.in
name=qubes-core-dom0-linux
rel=1.2.u25ver
ver=$(git -C $src show $ref:version)
t=$(mktemp -d); mkdir -p $t/rpmbuild/SOURCES $t/rpmbuild/SPECS
git -C $src archive --format=tar --prefix="$name-$ver/" $ref | gzip -n > "$t/rpmbuild/SOURCES/$name-$ver.tar.gz"
git -C $src show $ref:$specin | sed "s/@VERSION@/$ver/g; s/^Release:.*/Release:\t$rel%{?dist}/" > $t/rpmbuild/SPECS/x.spec
rpmbuild --define "_topdir $t/rpmbuild" -bb $t/rpmbuild/SPECS/x.spec > /work/logs/rpmbuild-$name-$rel.log 2>&1 || { tail -30 /work/logs/rpmbuild-$name-$rel.log; exit 1; }
find $t/rpmbuild/RPMS -name "$name-[0-9]*.rpm" -exec cp {} /work/build/patched/ \;
rm -rf $t
chown -R 1000:1000 /work/build /work/logs 2>/dev/null || true
