#!/bin/bash
# Runs inside fedora:44. /b = build dir with src.bundle. Builds RPMs from upstream main and from the PR branch.
set -eux
dnf -y -q install rpm-build make git python3-devel python3-setuptools python3-sphinx >/dev/null
git config --global --add safe.directory "*"
W=/work; rm -rf $W; mkdir -p $W
build() { # ref variant release
  ref=$1 variant=$2 rel=$3
  d=$W/$variant; git clone -q -b $ref /b/src.bundle $d; cd $d
  git log --oneline -n 3 > /b/rpms/$variant.gitlog
  git rev-parse HEAD^{tree} >> /b/rpms/$variant.gitlog
  name=$(awk '/^Name:/{print $2}' rpm_spec/qpdf-converter.spec.in); ver=$(cat version)
  git archive --prefix=$name-$ver/ -o $W/$name-$ver.tar.gz HEAD
  sed -e "s/@VERSION@/$ver/" -e "s/@CHANGELOG@//" -e "s/^Release:.*/Release:\t$rel%{dist}/" rpm_spec/qpdf-converter.spec.in > $W/$variant.spec
  rpmbuild -bb --define "_sourcedir $W" --define "_rpmdir /b/rpms/$variant" $W/$variant.spec > /b/rpms/$variant.buildlog 2>&1
  cd /
}
build main pdf-main 1.v5a.main
build archive-other-filesystem pdf-exdev 1.v5b.exdev
for v in pdf-main pdf-exdev; do echo "== $v: $(cd /b/rpms/$v && find . -name '*.rpm' -printf '%f ')"; cat /b/rpms/$v.gitlog; done
