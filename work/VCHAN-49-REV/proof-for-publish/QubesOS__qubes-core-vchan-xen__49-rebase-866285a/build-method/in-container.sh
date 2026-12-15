#!/bin/bash
# Runs inside v49-f41/v49-f44. /src = git checkout (ro), /out = output (rw), /qb = builderv2 source_rpm scripts (ro)
# usage: in-container.sh <dist> <spec>
set -euo pipefail
dist=$1 spec=$2
rm -rf /b; mkdir -p /b; cp -a /src /b/src; sd=/b/src
git config --global --add safe.directory "*"
mkdir -p /root/rpmbuild/SOURCES /out/rpms /out/srpms
/qb/generate-spec "$sd" "$sd/$spec.in" "$sd/$spec"
src0=$(basename "$(rpmspec -P "$sd/$spec" 2>/dev/null | awk '/^Source0?:/ && !n {print $2; n=1}')")
git -C "$sd" archive --format=tar.gz --prefix="${src0%.tar.gz}/" -o "/root/rpmbuild/SOURCES/$src0" HEAD
dnf -y -q builddep "$sd/$spec" > /out/builddep.log 2>&1 || { tail -20 /out/builddep.log; exit 1; }
rpm -q xen-devel gcc > /out/buildroot-versions.txt
pkg-config --modversion xencontrol >> /out/buildroot-versions.txt
rpmbuild -ba --define "dist $dist" "$sd/$spec" > /out/rpmbuild.log 2>&1 || { tail -40 /out/rpmbuild.log; exit 1; }
find /root/rpmbuild/RPMS -name "*.rpm" ! -name "*debug*" -exec cp {} /out/rpms/ \;
cp /root/rpmbuild/SRPMS/*.rpm /out/srpms/
git -C "$sd" log -1 --format="source HEAD %H %s" > /out/source-head.txt
cd /out/rpms && sha256sum *.rpm | tee /out/rpms.sha256
