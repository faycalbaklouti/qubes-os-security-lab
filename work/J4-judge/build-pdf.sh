#!/bin/bash
# Runs inside fedora:44. Builds qubes-pdf-converter from main + "Requires: qpdf" with the repo's own spec; downloads qpdf for the offline test.
set -eux
dnf -y -q install rpm-build make git python3-devel python3-setuptools python3-sphinx dnf-plugins-core >/dev/null
git config --global --add safe.directory "*"
W=/work; rm -rf $W; mkdir -p $W; cd /lane/fix/pdf
name=qubes-pdf-converter; ver=$(cat version)
git archive --prefix=$name-$ver/ -o $W/$name-$ver.tar.gz HEAD
sed -e "s/@VERSION@/$ver/" -e "s/@CHANGELOG@//" -e "s/^Release:.*/Release:\t1.j4.qpdf%{dist}/" rpm_spec/qpdf-converter.spec.in > $W/fix.spec
rpmbuild -bb --define "_sourcedir $W" --define "_rpmdir /lane/rpms" $W/fix.spec > /lane/rpms/build-pdf.log 2>&1
rpm -qpR /lane/rpms/noarch/qubes-pdf-converter-*.rpm | grep -v rpmlib
mkdir -p /lane/rpms/qpdf && cd /lane/rpms/qpdf && (dnf -y -q download qpdf-12.3.2-1.fc44 qpdf-libs-12.3.2-1.fc44 || dnf -y -q download qpdf qpdf-libs) && ls -la
