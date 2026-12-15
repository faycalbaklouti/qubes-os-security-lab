#!/bin/bash
# Runs inside fedora:44. /lane = J4 lane dir. Builds qubes-split-ssh from main + the one-line fix with the repo's own spec.
set -eux
dnf -y -q install rpm-build make git >/dev/null
git config --global --add safe.directory "*"
W=/work; rm -rf $W; mkdir -p $W; cd /lane/fix/split-ssh
name=qubes-split-ssh; ver=$(cat version)
git archive --prefix=$name-$ver/ -o $W/$name-$ver.tar.gz HEAD
sed -e "s/@VERSION@/$ver/" -e "s/@CHANGELOG@//" -e "s/^Release:.*/Release:\t1.j4.fix%{dist}/" rpm_spec/split-ssh.spec.in > $W/fix.spec
rpmbuild -bb --define "_sourcedir $W" --define "_rpmdir /lane/rpms" $W/fix.spec > /lane/rpms/build.log 2>&1
find /lane/rpms -name "*.rpm"
