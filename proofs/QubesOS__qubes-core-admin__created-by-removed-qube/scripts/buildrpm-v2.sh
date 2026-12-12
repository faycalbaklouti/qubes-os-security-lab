#!/bin/bash
# Build qubes-core-dom0-4.3.53-1.fix9963v2.fc41 from v4.3.53 + fix-9963 runtime diff.
# Host part: archive + spec from the src-v4353 worktree; container part: rpmbuild (Fedora 41).
set -ex
N=qubes-core-dom0
if [ "$1" != inner ]; then
  cd ~/backup-fixes-20261212/track-b-9963/src-v4353
  test "$(git rev-parse --abbrev-ref HEAD)" = fix-9963v2-v4.3.53
  test -z "$(git status --porcelain)"
  V=$(cat version); test "$V" = 4.3.53
  OUT=../rpms-v4353-v2; rm -rf $OUT; mkdir -p $OUT
  git archive --prefix=$N-$V/ -o $OUT/$N-$V.tar.gz HEAD
  sed -e "s/@VERSION@/$V/" -e "s/@BACKEND_VMM@/xen/" \
      -e "s/^Release:.*/Release:\t1.fix9963v2%{dist}/" \
      rpm_spec/core-dom0.spec.in > $OUT/core-dom0.spec
  git rev-parse HEAD > $OUT/SOURCE-COMMIT
  cd ..
  exec ./ctr.sh /src/buildrpm-v2.sh inner
fi
OUT=/src/rpms-v4353-v2
TOP=/root/rpmbuild; mkdir -p $TOP/SOURCES $TOP/SPECS
cp $OUT/$N-4.3.53.tar.gz $TOP/SOURCES/
cp $OUT/core-dom0.spec $TOP/SPECS/
dnf install -y -q dnf-plugins-core >/dev/null
dnf builddep -y -q --skip-unavailable $TOP/SPECS/core-dom0.spec
# python3-xen ships only in the Qubes dom0 repo and is not used at build time
NODEPS=
rpm -q python3-xen || NODEPS=--nodeps
rpmbuild -bb $NODEPS --define "dist .fc41" $TOP/SPECS/core-dom0.spec
cp $TOP/RPMS/noarch/$N-4.3.53-1.fix9963v2.fc41.noarch.rpm $OUT/
cd $OUT && sha256sum *.rpm > SHA256SUMS
