#!/bin/bash
# runs in fedora 41 container; /b = build dir
set -ex
dnf -y -q install rpm-build createrepo_c git make >/dev/null
cd /b/repo41
dnf download -q --resolve --arch x86_64 --arch noarch pamtester ImageMagick xwininfo
curl -sSfO https://yum.qubes-os.org/r4.3/current/dom0/fc41/rpm/qubes-yubikey-dom0-1.3.1-1.fc41.noarch.rpm
createrepo_c -q .
# patched yubikey build with the project spec
for rev in da8f9e3:e2estock f4dd1e1:e2epatched; do
  c=${rev%%:*}; tag=${rev##*:}
  rm -rf /tmp/yk; git clone -q /b/src/yubikey /tmp/yk; git -C /tmp/yk checkout -q $c
  cd /tmp/yk; v=$(cat version)
  sed -e "s/@VERSION@/$v/" -e "s/^Release:.*/Release: 1.$tag%{?dist}/" -e "s/@CHANGELOG@//" rpm_spec/qubes-yubikey-dom0.spec.in > /tmp/yk.spec
  mkdir -p ~/rpmbuild/SOURCES; git archive --prefix=qubes-yubikey-dom0-$v/ -o ~/rpmbuild/SOURCES/qubes-yubikey-dom0-$v.tar.gz HEAD
  rpmbuild -bb /tmp/yk.spec >/dev/null
  cd /b
done
cp ~/rpmbuild/RPMS/noarch/*.rpm /b/out41/
ls -la /b/repo41 | wc -l; ls /b/out41
