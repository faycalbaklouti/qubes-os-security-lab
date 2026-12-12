#!/bin/bash
# runs inside fedora:41: builds stock (d19b7de) and patched (d19b7de + kit patch) RPMs
set -euxo pipefail
dnf -y -q install rpm-build git python3 >/dev/null
git config --global --add safe.directory "*"
for v in stock patched; do
  rm -rf /w/$v && mkdir -p /w/$v/{SOURCES,SPECS}
  git -C /b/src worktree remove --force /w/wt-$v 2>/dev/null || true
  git clone -q /b/src /w/wt-$v && git -C /w/wt-$v checkout -q d19b7de1a14db30e59918a16077499faa7c2bb16
  if [ $v = patched ]; then git -C /w/wt-$v -c user.name=x -c user.email=x@x am -q /b/0001-Save-the-USB-keyboard-choice-in-initial-setup.patch; fi
  git -C /w/wt-$v log -2 --format="%H %s"
  ver=$(cat /w/wt-$v/version)
  rel=1; [ $v = patched ] && rel=1.1.usbkbd
  sed -e "s/@VERSION@/$ver/" -e "s/^Release:.*/Release:        $rel%{?dist}/" /w/wt-$v/qubes-anaconda-addon.spec.in > /w/$v/SPECS/qubes-anaconda-addon.spec
  git -C /w/wt-$v archive --prefix=qubes-anaconda-addon-$ver/ -o /w/$v/SOURCES/qubes-anaconda-addon-$ver.tar.gz HEAD
  rpmbuild -bb --define "_topdir /w/$v" --define "dist .fc41" /w/$v/SPECS/qubes-anaconda-addon.spec >/b/rpmbuild-$v.log 2>&1
  mkdir -p /b/out/$v && cp /w/$v/RPMS/noarch/*.rpm /b/out/$v/
done
sha256sum /b/out/*/*.rpm
