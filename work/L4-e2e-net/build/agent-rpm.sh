#!/bin/bash
# L4 lane: build all qubes-core-agent RPMs (Fedora 44) from a git ref of the lane clone.
# usage: agent-rpm.sh <ref> <release-suffix> <outdir>
set -euo pipefail
L=/srv/qubes-lab/runs/completion-20261212/L4-e2e-net
ref=$1; rel=$2; out=$3
src=$L/build/src-$rel
rm -rf "$src"; mkdir -p "$src" "$out"
git -C $L/build/qubes-core-agent-linux archive "$ref" | tar -C "$src" -xf -
git -C $L/build/qubes-core-agent-linux rev-parse "$ref" > "$out/SOURCE_COMMIT"
key=$src/package-managers/RPM-GPG-KEY-qubes-4.3-primary
podman run --rm --network=host -v "$src":/src:ro -v "$out":/out -v "$key":/key.asc:ro registry.fedoraproject.org/fedora:44 bash -c "set -euo pipefail
  rpm --import /key.asc
  printf '[qubes-vm]\nname=Qubes R4.3 VM\nbaseurl=https://yum.qubes-os.org/r4.3/current/vm/fc44\ngpgcheck=1\nrepo_gpgcheck=0\ngpgkey=file:///key.asc\n' > /etc/yum.repos.d/qubes-vm.repo
  dnf -y -q install rpm-build dnf-plugins-core tar >/dev/null
  cp -a /src /b && cd /b && v=\$(cat version)
  sed -e \"s/@VERSION@/\$v/g\" -e \"s/@REL@/1.$rel/g\" -e \"s/@BACKEND_VMM@/xen/g\" -e \"s/@CHANGELOG@//\" -e \"s/^Release:.*/Release:    1.$rel%{?dist}/\" rpm_spec/core-agent.spec.in > /tmp/core-agent.spec
  dnf -y -q builddep /tmp/core-agent.spec > /tmp/builddep.log 2>&1 || { echo BUILDDEP_FAILED; tail -20 /tmp/builddep.log; }
  mkdir -p ~/rpmbuild/SOURCES && tar -C / --transform \"s,^b,qubes-core-agent-\$v,\" -czf ~/rpmbuild/SOURCES/qubes-core-agent-\$v.tar.gz b
  rpmbuild -bb /tmp/core-agent.spec > /out/rpmbuild.log 2>&1 && echo RPMBUILD_OK || { echo RPMBUILD_FAILED; tail -30 /out/rpmbuild.log; exit 1; }
  find ~/rpmbuild/RPMS -name '*.rpm' ! -name '*debug*' -exec cp {} /out/ \;
  cd /out && sha256sum *.rpm > SHA256SUMS && ls"
