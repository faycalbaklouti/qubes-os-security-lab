#!/bin/bash
set -ex
dnf -y -q install rpm-build createrepo_c git make gcc pandoc python3-setuptools >/dev/null
cd /b/repo44
dnf download -q --resolve --arch x86_64 --arch noarch rofi xclip git-core
createrepo_c -q .
for rev in 7cf7339:e2estock 507bee8:e2epatched; do
  c=${rev%%:*}; tag=${rev##*:}
  rm -rf /tmp/sg; git clone -q /b/src/splitgpg /tmp/sg; git -C /tmp/sg checkout -q $c
  cd /tmp/sg; v=$(cat version)
  sed -e "s/@VERSION@/$v/" -e "s/^Release:.*/Release: 1.$tag%{?dist}/" -e "s/@CHANGELOG@//" rpm_spec/gpg-split.spec.in > /tmp/sg.spec
  mkdir -p ~/rpmbuild/SOURCES; git archive --prefix=qubes-gpg-split-$v/ -o ~/rpmbuild/SOURCES/qubes-gpg-split-$v.tar.gz HEAD
  rpmbuild -bb /tmp/sg.spec > /tmp/rb-$tag.log 2>&1 || { tail -40 /tmp/rb-$tag.log; exit 1; }
  cd /b
done
cp ~/rpmbuild/RPMS/x86_64/qubes-gpg-split-2*.rpm /b/out44/
ls /b/out44; ls /b/repo44 | wc -l
