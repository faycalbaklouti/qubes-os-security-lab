#!/bin/bash
# Runs inside the builder container. /src = a qubes-anaconda tree, /tarball = dir with the anaconda tarball,
# /out = where RPMs and logs go. Builds the way the spec says (rpmbuild -ba), nothing skipped.
set -euo pipefail
mkdir -p /root/rpmbuild/{SOURCES,SPECS}
cp /src/*.patch /src/*.ks /src/*.conf /src/*.json /src/*.html /root/rpmbuild/SOURCES/
cp /tarball/anaconda-"$(cat /src/version)".tar.bz2 /root/rpmbuild/SOURCES/
printf '%s  %s\n' "$(cat /src/anaconda-"$(cat /src/version)".tar.bz2.sha512)" \
    /root/rpmbuild/SOURCES/anaconda-"$(cat /src/version)".tar.bz2 | sha512sum --strict -c -
/mkspec.sh /src /root/rpmbuild/SPECS/anaconda.spec
rpm -q rpm-build gcc python3 | tr '\n' ' '; echo
rpmbuild -ba /root/rpmbuild/SPECS/anaconda.spec
find /root/rpmbuild/RPMS /root/rpmbuild/SRPMS -name '*.rpm' -exec cp {} /out/ \;
cd /out && sha256sum ./*.rpm > SHA256SUMS && ls -la
