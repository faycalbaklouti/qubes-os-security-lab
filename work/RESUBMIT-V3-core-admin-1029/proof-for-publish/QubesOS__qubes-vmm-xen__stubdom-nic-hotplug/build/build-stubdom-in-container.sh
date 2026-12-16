#!/bin/bash
# Runs inside the expu31-fc41 container: rpmbuild -bb of /work/SPECS/xen-hvm-stubdom-linux.spec with /work/SOURCES.
set -euo pipefail
DIST="$1"
export HOME=/root
mkdir -p /work/logs /work/rpmbuild /work/RPMS
cat /root/buildenv-versions.txt > /work/logs/buildenv-versions.txt
echo "container build start $(date -u +%FT%TZ) nproc=$(nproc)" | tee /work/logs/build-meta.txt
set +e
rpmbuild -bb --define "_topdir /work/rpmbuild" --define "_sourcedir /work/SOURCES" --define "dist $DIST" --define "_smp_ncpus_max 8" /work/SPECS/xen-hvm-stubdom-linux.spec > /work/logs/rpmbuild.log 2>&1
rc=$?
set -e
echo "rpmbuild rc=$rc $(date -u +%FT%TZ)" | tee -a /work/logs/build-meta.txt
find /work/rpmbuild/RPMS -name '*.rpm' -exec cp {} /work/RPMS/ ;
rm -rf /work/rpmbuild/BUILD /work/rpmbuild/BUILDROOT
(cd /work/RPMS && sha256sum *.rpm) | tee -a /work/logs/build-meta.txt
exit $rc
