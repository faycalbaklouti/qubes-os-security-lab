#!/bin/bash
set -eu
exec 2>&1
OUT=/out
DIST=$1
head -2 /etc/os-release
rpm -q qubes-libvchan-xen-devel gcc python3 rpm-build | sed 's/^/build env: /'
cp -a /src /root/src && cd /root/src
git config --global --add safe.directory '*'
VER=$(cat version)
git log -2 --format='source: %H %s'
echo "source tree $(git rev-parse 'HEAD^{tree}'), version $VER, dist $DIST"
mkdir -p ~/rpmbuild/SOURCES ~/rpmbuild/SPECS
git archive --prefix=qubes-core-qrexec-$VER/ -o ~/rpmbuild/SOURCES/qubes-core-qrexec-$VER.tar.gz HEAD
for s in qubes-qrexec qubes-qrexec-dom0; do
    sed -e "s/@VERSION@/$VER/g" -e '/@CHANGELOG@/d' rpm_spec/$s.spec.in > ~/rpmbuild/SPECS/$s.spec
done
rpmbuild -bb --define "dist $DIST" ~/rpmbuild/SPECS/qubes-qrexec.spec > $OUT/rpmbuild-base.log 2>&1 || { tail -n 30 $OUT/rpmbuild-base.log; exit 1; }
dnf install -y -q ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-libs-$VER-*.rpm ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-devel-$VER-*.rpm 2>&1 | tail -n 2
rpmbuild -bb --define "dist $DIST" ~/rpmbuild/SPECS/qubes-qrexec-dom0.spec > $OUT/rpmbuild-dom0.log 2>&1 || { tail -n 30 $OUT/rpmbuild-dom0.log; exit 1; }
cp ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-$VER-*.rpm ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-libs-$VER-*.rpm ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-dom0-$VER-*.rpm $OUT/
cd $OUT
ls -la *.rpm
sha256sum *.rpm | tee SHA256SUMS
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH} requires:\n' qubes-core-qrexec-dom0-*.rpm; rpm -qp --requires qubes-core-qrexec-dom0-*.rpm | grep -i qrexec
mkdir -p /tmp/x && cd /tmp/x && rpm2cpio $OUT/qubes-core-qrexec-$VER-*.rpm | cpio -idm --quiet './usr/lib/python3*/site-packages/qrexec/policy/parser.py'
sha256sum usr/lib/python3*/site-packages/qrexec/policy/parser.py
grep -n 'service=' usr/lib/python3*/site-packages/qrexec/policy/parser.py
echo "RPM_DONE"
