#!/bin/bash
# Runs inside fedora:44. /lane = K2 lane dir. Builds RPMs from upstream main and main+patches.
set -eux
dnf -y -q install rpm-build make git python3-devel python3-setuptools python3-sphinx >/dev/null
git config --global user.name build; git config --global user.email build@localhost
git config --global --add safe.directory "*"
W=/work; rm -rf $W; mkdir -p $W
build() { # repo spec variant release patches...
  repo=$1 spec=$2 variant=$3 rel=$4; shift 4
  d=$W/$variant; git clone -q /lane/src/$repo $d; cd $d
  for p in "$@"; do git am -q "$p"; done
  git log --oneline -n $(( $# + 1 )) > /lane/rpms/$variant.gitlog
  name=$(awk "/^Name:/{print \$2}" rpm_spec/$spec.spec.in); ver=$(cat version)
  git archive --prefix=$name-$ver/ -o $W/$name-$ver.tar.gz HEAD
  sed -e "s/@VERSION@/$ver/" -e "s/@CHANGELOG@//" -e "s/^Release:.*/Release:\t$rel%{dist}/" rpm_spec/$spec.spec.in > $W/$variant.spec
  rpmbuild -bb --define "_sourcedir $W" --define "_rpmdir /lane/rpms/$variant" $W/$variant.spec > /lane/rpms/$variant.buildlog 2>&1
  cd /
}
build qubes-app-linux-pdf-converter qpdf-converter pdf-main 1.k2a.main
build qubes-app-linux-pdf-converter qpdf-converter pdf-exdev 1.k2b.exdev /kits/pdf-converter-archive-exdev/patch/0001-client-archive-originals-stored-on-another-filesyste.patch
build qubes-app-linux-pdf-converter qpdf-converter pdf-pages 1.k2c.pages /kits/pdf-converter-pages-metadata/patch/0001-server-read-the-page-count-only-from-the-Pages-line.patch
build qubes-app-linux-split-ssh split-ssh ssh-main 1.k2a.main
build qubes-app-linux-split-ssh split-ssh ssh-filter 1.k2b.filter /kits/split-ssh-agent-filter/patch/0001-qubes.SshAgent-allow-only-listing-keys-and-signing.patch /kits/split-ssh-agent-filter/patch/0002-ssh-agent-filter-allow-the-session-bind-extension.patch /kits/split-ssh-agent-filter/patch/0003-ssh-agent-filter-report-connection-errors-without-a-.patch
find /lane/rpms -name "*.rpm" | sort
for f in $(find /lane/rpms -name "*.rpm" | sort); do echo "== $f"; rpm -qpR $f | grep -v rpmlib; done
