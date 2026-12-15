#!/bin/bash
# Runs inside a fedora:41 container: build the dom0 packages of qubes-core-qrexec
# from a source tree the way the spec files describe, with the Qubes R4.3 dom0
# repository for build dependencies.
# usage: rpm-inner.sh <tree under /work> <release suffix> <output dir under /work/out>
set -eu
TREE=$1; SUFFIX=$2; OUT=/work/out/$3
exec 2>&1
rpm --import /work/in/RPM-GPG-KEY-qubes-4.3-primary
cat > /etc/yum.repos.d/qubes-dom0.repo <<'EOS'
[qubes-dom0-current]
name=Qubes Host Repository (updates)
baseurl=https://yum.qubes-os.org/r4.3/current/host/fc41
enabled=1
gpgcheck=1
gpgkey=file:///work/in/RPM-GPG-KEY-qubes-4.3-primary
EOS
dnf install -y -q rpm-build dnf-plugins-core gcc make git systemd-devel pam-devel \
    python3-devel python3-setuptools python3-sphinx python3-recommonmark \
    python3-rpm-macros systemd-rpm-macros qubes-libvchan-xen-devel 2>&1 | tail -n 3
rpm -q qubes-libvchan-xen-devel gcc python3 | sed 's/^/build env: /'
cd /work/$TREE
VER=$(cat version)
mkdir -p ~/rpmbuild/SOURCES ~/rpmbuild/SPECS "$OUT"
git archive --prefix=qubes-core-qrexec-$VER/ -o ~/rpmbuild/SOURCES/qubes-core-qrexec-$VER.tar.gz HEAD
for s in qubes-qrexec qubes-qrexec-dom0; do
    sed -e "s/@VERSION@/$VER/g" -e '/@CHANGELOG@/d' rpm_spec/$s.spec.in > ~/rpmbuild/SPECS/$s.spec
done
DIST=".${SUFFIX}fc41"
[ "$SUFFIX" = "-" ] && DIST=".fc41"
rpmbuild -bb --define "dist $DIST" ~/rpmbuild/SPECS/qubes-qrexec.spec > "$OUT/rpmbuild-base.log" 2>&1 || { tail -n 30 "$OUT/rpmbuild-base.log"; exit 1; }
dnf install -y -q ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-libs-$VER-*.rpm ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-devel-$VER-*.rpm 2>&1 | tail -n 2
rpmbuild -bb --define "dist $DIST" ~/rpmbuild/SPECS/qubes-qrexec-dom0.spec > "$OUT/rpmbuild-dom0.log" 2>&1 || { tail -n 30 "$OUT/rpmbuild-dom0.log"; exit 1; }
cp ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-$VER-*.rpm ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-libs-$VER-*.rpm ~/rpmbuild/RPMS/x86_64/qubes-core-qrexec-dom0-$VER-*.rpm "$OUT/"
git -C /work/$TREE log -1 --format='source commit %H %s' | tee "$OUT/SOURCE"
ls -la "$OUT"/*.rpm
sha256sum "$OUT"/*.rpm | tee "$OUT/SHA256SUMS"
if [ "$3" = "official" ]; then :; fi
echo "RPM_INNER_DONE $3"
