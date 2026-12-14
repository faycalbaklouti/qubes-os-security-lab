#!/bin/bash
# Build qubes-manager as an RPM from a source tree: build-rpm.sh <release suffix>
set -eu
suffix="$1"
ver=$(cat version); rel=$(cat rel)$suffix
echo "### building qubes-manager-$ver-$rel on $(rpm -E %fedora) with $(rpm -q rpm-build python3-pyqt6-devel qt6-qtbase-devel | tr '\n' ' ')"
mkdir -p "$HOME/rpmbuild/SOURCES"
tar -czf "$HOME/rpmbuild/SOURCES/qubes-manager-$ver.tar.gz" --transform "s,^\.,qubes-manager-$ver," --exclude=./pkgs .
sed -e "s:@VERSION@:$ver:g" -e "s:@REL@:$rel:g" -e "s:@CHANGELOG@::g" rpm_spec/qmgr.spec.in > /tmp/qmgr.spec
rpmbuild -bb /tmp/qmgr.spec --define "dist .fc41" > /out/rpmbuild.log 2>&1 && echo "rpmbuild exit: 0" || { echo "rpmbuild FAILED"; tail -30 /out/rpmbuild.log; exit 1; }
cp "$HOME"/rpmbuild/RPMS/noarch/*.rpm /out/
ls -la /out/*.rpm
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} buildhost=%{BUILDHOST}\n' /out/*.rpm
