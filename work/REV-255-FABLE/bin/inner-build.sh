#!/bin/bash
set -euo pipefail
dnf -q -y install rpm-build gcc make git python3-devel python3-setuptools systemd-rpm-macros pandoc cpio >/dev/null 2>&1
rpm --import /work/keys/RPM-GPG-KEY-qubes-4.3-primary
echo "== signatures of the downloaded official RPMs"
rpm -K /work/build/official/*.rpm
printf '[q]\nname=q\nbaseurl=https://yum.qubes-os.org/r4.3/current/dom0/fc41/\nenabled=1\ngpgcheck=1\ngpgkey=file:///work/keys/RPM-GPG-KEY-qubes-4.3-primary\n' > /etc/yum.repos.d/q.repo
dnf -y install qubes-utils-devel 2>&1 | tail -3
git config --global --add safe.directory '*'
src=/src
name=qubes-core-dom0-linux
specin=rpm_spec/core-dom0-linux.spec.in
for pair in test-patched:1.1.pr255 test-reverted:1.2.pr255rev; do
  ref=${pair%%:*}; rel=${pair#*:}
  ver=$(git -C $src show "$ref:version")
  t=$(mktemp -d); mkdir -p "$t/rpmbuild/SOURCES" "$t/rpmbuild/SPECS"
  git -C $src archive --format=tar --prefix="$name-$ver/" "$ref" | gzip -n > "$t/rpmbuild/SOURCES/$name-$ver.tar.gz"
  git -C $src show "$ref:$specin" | sed "s/@VERSION@/$ver/g; s/@CHANGELOG@//; s/^Release:.*/Release:\t$rel%{?dist}/" > "$t/rpmbuild/SPECS/x.spec"
  rpmbuild --define "_topdir $t/rpmbuild" -bb "$t/rpmbuild/SPECS/x.spec" > "/work/build/logs/rpmbuild-$name-$rel.log" 2>&1 || { tail -40 "/work/build/logs/rpmbuild-$name-$rel.log"; exit 1; }
  find "$t/rpmbuild/RPMS" -name "$name-*.rpm" ! -name '*debug*' -exec cp {} /work/build/rpms/ \;
  rm -rf "$t"
  echo "built $ref ($(git -C $src rev-parse --short "$ref")) as $ver-$rel"
done
cd /work/build/rpms
for f in *.rpm; do echo "== $f"; rpm -qlp "$f" | grep 90qubes-udev || true; done
sha256sum ./*.rpm
