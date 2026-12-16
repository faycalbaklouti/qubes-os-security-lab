#!/bin/bash
# Runs inside rv3v49-f41/rv3v49-f44. /src = git checkout (ro), /out = output (rw),
# /qb = builderv2 source_rpm scripts (ro).
# usage: in-container.sh <dist> <spec> [rfc]
# With "rfc", the kernel-headers copy of <xen/evtchn.h> gets the IOCTL_EVTCHN_STATUS
# definition from the Linux RFC sent to xen-devel on 11 Dec 2026 before the build.
set -euo pipefail
dist=$1 spec=$2 rfc=${3:-}
rm -rf /b; mkdir -p /b; cp -a /src /b/src; sd=/b/src
git config --global --add safe.directory "*"
mkdir -p /root/rpmbuild/SOURCES /out/rpms /out/srpms
/qb/generate-spec "$sd" "$sd/$spec.in" "$sd/$spec"
src0=$(basename "$(rpmspec -P "$sd/$spec" 2>/dev/null | awk '/^Source0?:/ && !n {print $2; n=1}')")
git -C "$sd" archive --format=tar.gz --prefix="${src0%.tar.gz}/" -o "/root/rpmbuild/SOURCES/$src0" HEAD
dnf -y -q builddep "$sd/$spec" > /out/builddep.log 2>&1 || { tail -20 /out/builddep.log; exit 1; }
if [ "$rfc" = rfc ]; then
  h=/usr/include/xen/evtchn.h
  rpm -qf "$h" > /out/rfc-header.txt
  python3 - "$h" <<'PY'
import sys
p = sys.argv[1]
s = open(p).read()
add = """
#define IOCTL_EVTCHN_STATUS				\\
	_IOC(_IOC_READ|_IOC_WRITE, 'E', 8, sizeof(struct ioctl_evtchn_status))
struct ioctl_evtchn_status {
	unsigned int dom;
	unsigned int port;
	unsigned int status;
};
"""
i = s.rindex("#endif")
open(p, "w").write(s[:i] + add + "\n" + s[i:])
PY
  grep -n -A6 'define IOCTL_EVTCHN_STATUS' "$h" >> /out/rfc-header.txt
fi
rpm -q xen-devel kernel-headers gcc > /out/buildroot-versions.txt
pkg-config --modversion xencontrol >> /out/buildroot-versions.txt
rpmbuild -ba --define "dist $dist" "$sd/$spec" > /out/rpmbuild.log 2>&1 || { tail -40 /out/rpmbuild.log; exit 1; }
find /root/rpmbuild/RPMS -name "*.rpm" ! -name "*debug*" -exec cp {} /out/rpms/ \;
cp /root/rpmbuild/SRPMS/*.rpm /out/srpms/
git -C "$sd" log -1 --format="source HEAD %H tree %T %s" > /out/source-head.txt
cd /out/rpms && sha256sum *.rpm | tee /out/rpms.sha256
