#!/bin/bash
# runs inside fedora:41; /src = git clone, /out = results
set -e
dnf -y -q install rpm-build git make python3-devel python3-setuptools python3-pyqt6-devel qt6-qtbase-devel qt6-linguist >/dev/null
git config --global --add safe.directory /src
for v in stock:v4.3.25-1:1.k3stock fix:k3-patched:1.k3fix; do
  IFS=: read name ref rel <<<"$v"
  T=/tmp/rb-$name; rm -rf $T; mkdir -p $T/SOURCES $T/SPECS
  cd /src
  ver=$(git show $ref:version)
  git archive --format=tar.gz --prefix=qubes-manager-$ver/ -o $T/SOURCES/qubes-manager-$ver.tar.gz $ref
  git show $ref:rpm_spec/qmgr.spec.in | sed -e "s/@VERSION@/$ver/" -e "s/@REL@/$rel/" -e "s/@CHANGELOG@//" > $T/SPECS/qmgr.spec
  echo "== $name: $(git rev-parse $ref) version $ver release $rel"
  rpmbuild -bb --define "_topdir $T" --define "dist .fc41" $T/SPECS/qmgr.spec >$T/build.log 2>&1 || { tail -40 $T/build.log; exit 1; }
  cp $T/RPMS/noarch/*.rpm /out/; cp $T/build.log /out/build-$name.log
done
rpm -q rpm python3 python3-pyqt6-devel
