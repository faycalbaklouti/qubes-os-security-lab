#!/bin/bash
# usage: in-container.sh <dist> <spec>...: build the given rpm_spec/*.spec.in from /src into /out
set -euo pipefail
dist=$1; shift
cp -a /src /b && cd /b
git config --global --add safe.directory '*'
VER=$(cat version)
git log -1 --format="source HEAD %H %s" | tee /out/source-head.txt
echo "source tree $(git rev-parse 'HEAD^{tree}'), version $VER, dist $dist" | tee -a /out/source-head.txt
mkdir -p ~/rpmbuild/SOURCES
git archive --prefix=qubes-core-qrexec-$VER/ -o ~/rpmbuild/SOURCES/qubes-core-qrexec-$VER.tar.gz HEAD
for spec in "$@"; do
  sed -e "s/@VERSION@/$VER/g" -e '/@CHANGELOG@/d' rpm_spec/$spec.spec.in > /b/$spec.spec
  dnf -y -q builddep /b/$spec.spec > /out/builddep-$spec.log 2>&1 || { tail -20 /out/builddep-$spec.log; exit 1; }
  rpmbuild -bb --define "dist $dist" --define "_smp_ncpus_max 4" /b/$spec.spec > /out/rpmbuild-$spec.log 2>&1 || { tail -40 /out/rpmbuild-$spec.log; exit 1; }
  find ~/rpmbuild/RPMS -name "qubes-core-qrexec-devel-*.rpm" -o -name "qubes-core-qrexec-libs-*.rpm" | xargs -r dnf -y -q install > /dev/null 2>&1 || true
done
mkdir -p /out/rpms
find ~/rpmbuild/RPMS -name "*.rpm" ! -name "*debug*" -exec cp {} /out/rpms/ \;
cd /out/rpms && sha256sum *.rpm | tee /out/rpms.sha256
