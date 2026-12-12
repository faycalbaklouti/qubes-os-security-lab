#!/bin/sh
# Build qubes-core-dom0 4.3.53 + fix-9739 in a Fedora 41 container.
set -eu
cd "$(dirname "$0")"
top=$PWD
rm -rf rpmbuild
mkdir -p rpmbuild/SOURCES rpmbuild/SPECS rpms logs
ver=$(git -C qubes-core-admin show v4353-fix9739:version)
git -C qubes-core-admin archive --format=tar.gz \
  --prefix="qubes-core-dom0-$ver/" v4353-fix9739 \
  > "rpmbuild/SOURCES/qubes-core-dom0-$ver.tar.gz"
git -C qubes-core-admin show v4353-fix9739:rpm_spec/core-dom0.spec.in \
  | sed -e "s/@VERSION@/$ver/" -e "s/@BACKEND_VMM@/xen/" \
        -e "s/^Release:.*/Release:\t1.fix9739%{dist}/" \
        -e "s/^@CHANGELOG@/* Sat Dec 12 2026 faycalbaklouti - $ver-1.fix9739\n- backup: don't hang on errors when writing to a qube (QubesOS\/qubes-issues#9739)/" \
  > rpmbuild/SPECS/qubes-core-dom0.spec
podman run --rm -v "$top/rpmbuild:/root/rpmbuild:Z" qca-f41 sh -c '
set -e
dnf install -y -q dnf-plugins-core >/dev/null
dnf builddep -y -q --skip-unavailable /root/rpmbuild/SPECS/qubes-core-dom0.spec
rpmbuild -ba --nodeps --define "dist .fc41" /root/rpmbuild/SPECS/qubes-core-dom0.spec
' > logs/rpmbuild.log 2>&1
cp rpmbuild/RPMS/noarch/*.rpm rpmbuild/SRPMS/*.rpm rpms/
ls -l rpms
