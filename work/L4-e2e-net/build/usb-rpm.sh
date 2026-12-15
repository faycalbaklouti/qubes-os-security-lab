#!/bin/bash
set -euo pipefail
ref=$1; rel=$2; out=$3
L=/srv/qubes-lab/runs/completion-20261212/L4-e2e-net/build
src=$L/src-usb-$rel; rm -rf $src $out; mkdir -p $src $out
git -C $L/qubes-app-linux-usb-proxy archive $ref | tar -C $src -xf -
git -C $L/qubes-app-linux-usb-proxy rev-parse $ref > $out/SOURCE_COMMIT
podman run --rm -v $src:/src:ro -v $out:/out registry.fedoraproject.org/fedora:41 bash -c "set -e
dnf -y -q install rpm-build make python3-devel python3-setuptools tar >/dev/null
cp -a /src /b; cd /b; v=\$(cat version)
sed -e \"s/@VERSION@/\$v/\" -e \"s/@CHANGELOG@//\" -e \"s/^Release:.*/Release:\t1.$rel%{?dist}/\" rpm_spec/qubes-usb-proxy-dom0.spec.in > /tmp/s.spec
mkdir -p ~/rpmbuild/SOURCES; tar -C / --transform \"s,^b,qubes-usb-proxy-\$v,\" -czf ~/rpmbuild/SOURCES/qubes-usb-proxy-\$v.tar.gz b
rpmbuild -bb --nocheck /tmp/s.spec > /out/rpmbuild.log 2>&1 && echo OK || { tail -20 /out/rpmbuild.log; exit 1; }
cp ~/rpmbuild/RPMS/noarch/*.rpm /out/; cd /out; sha256sum *.rpm > SHA256SUMS; ls"
