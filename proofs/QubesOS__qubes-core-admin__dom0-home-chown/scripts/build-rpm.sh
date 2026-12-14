#!/bin/sh
# Build qubes-core-dom0 4.3.53 + the #8867 fix with the repo's own spec, in a Fedora 41 container (same way as the earlier backup proof).
set -eu
B=rpm
REPO=src/qubes-core-admin
REF=v4353-fix8867
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ) ref=$(git -C $REPO rev-parse $REF)"
rm -rf $B/rpmbuild; mkdir -p $B/rpmbuild/SOURCES $B/rpmbuild/SPECS $B/rpms
ver=$(git -C $REPO show $REF:version)
git -C $REPO archive --format=tar.gz --prefix="qubes-core-dom0-$ver/" $REF > "$B/rpmbuild/SOURCES/qubes-core-dom0-$ver.tar.gz"
git -C $REPO show $REF:rpm_spec/core-dom0.spec.in \
  | sed -e "s/@VERSION@/$ver/" -e "s/@BACKEND_VMM@/xen/" \
        -e "s/^Release:.*/Release:\t1.fix8867%{dist}/" \
        -e "s/^@CHANGELOG@/* Mon Dec 14 2026 faycalbaklouti - $ver-1.fix8867\n- backup: don't chown dom0 home before backup (QubesOS\/qubes-issues#8867)/" \
  > $B/rpmbuild/SPECS/qubes-core-dom0.spec
grep -n -E '^(Version|Release|Source0)' $B/rpmbuild/SPECS/qubes-core-dom0.spec
podman run --rm -v "$B/rpmbuild:/root/rpmbuild:Z" docker.io/library/fedora:41 sh -c '
set -e
dnf install -y -q dnf-plugins-core rpm-build >/dev/null
dnf builddep -y -q --skip-unavailable /root/rpmbuild/SPECS/qubes-core-dom0.spec
rpmbuild -ba --nodeps --define "dist .fc41" /root/rpmbuild/SPECS/qubes-core-dom0.spec
' > $B/rpmbuild.log 2>&1
cp $B/rpmbuild/RPMS/noarch/*.rpm $B/rpmbuild/SRPMS/*.rpm $B/rpms/
ls -l $B/rpms; sha256sum $B/rpms/*.rpm
echo "BUILD_DONE $(date -u +%FT%TZ)"
