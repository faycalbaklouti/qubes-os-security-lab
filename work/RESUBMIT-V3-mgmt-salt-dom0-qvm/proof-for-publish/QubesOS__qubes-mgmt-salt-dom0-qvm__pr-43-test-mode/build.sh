#!/bin/sh
set -e
dnf -y -q install rpm-build make >/dev/null
mkdir -p /root/rpmbuild/SOURCES /root/rpmbuild/SPECS
cd /root/rpmbuild
rpm -i --nosignature /b/qubes-mgmt-salt-dom0-qvm-4.3.8-1.fc41.src.rpm
cp /b/fix.patch SOURCES/
ls SPECS SOURCES
spec=$(ls SPECS/*.spec)
grep -n '^Release\|^Source0\|%setup' $spec
sed -i 's/^Release:.*/Release:   2.rv3testmode%{?dist}/' $spec
sed -i 's/^Source0:.*/&\nPatch0: fix.patch/' $spec
sed -i 's/^%setup -q$/%setup -q\n%patch -P0 -p1/' $spec
grep -n '^Release\|^Patch0\|%patch\|%setup' $spec
rpmbuild -bb --define 'dist .fc41' $spec 2>&1 | tail -5
cp RPMS/noarch/*.rpm /b/
