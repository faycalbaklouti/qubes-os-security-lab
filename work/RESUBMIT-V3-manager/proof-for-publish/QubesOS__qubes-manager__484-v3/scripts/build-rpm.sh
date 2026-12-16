#!/bin/bash
set -euo pipefail
src=$1 rel=$2 out=$3
top=/tmp/build
mkdir -p "$top"/{SOURCES,BUILD,SPECS,RPMS,SRPMS}
cd "$src"
name=qubes-manager-$(cat version)
git archive --prefix="$name/" HEAD | tar -xf - -C "$top"
tar -C "$top" -czf "$top/SOURCES/$name.tar.gz" "$name"
sed -e "s/@VERSION@/$(cat version)/" -e "s/@REL@/$rel/" -e '/@CHANGELOG@/d' "$top/$name/rpm_spec/qmgr.spec.in" > "$top/SPECS/qmgr.spec"
grep -E '^(Version|Release):' "$top/SPECS/qmgr.spec"
rpmbuild --define "_topdir $top" -bb "$top/SPECS/qmgr.spec" > /tmp/rpmbuild.log 2>&1 || { tail -30 /tmp/rpmbuild.log; exit 1; }
cp -v "$top"/RPMS/noarch/*.rpm "$out"/
rpm -qpl "$top"/RPMS/noarch/qubes-manager-*.rpm | grep -E '/(tests/test_)?clipboard\.py$'
