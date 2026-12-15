#!/bin/bash
# Build qubes-core-dom0 for a Fedora 41 dom0 from a git ref of this lane's clone, with rpmbuild and the
# repository's own spec (rpm_spec/core-dom0.spec.in), in a fresh Fedora 41 container. Build dependencies that
# Fedora does not ship come from the Qubes R4.3 dom0 repository, checked with the Qubes 4.3 key.
# usage: build-core-dom0.sh <git-ref> <release-suffix>
set -euo pipefail
G=/srv/lanes/RESUBMIT-CODE-core-admin-w2a/src/qubes-core-admin
O=/srv/lanes/RESUBMIT-CODE-core-admin-w2a-scratch/rpms
KEY=/srv/lanes/RESUBMIT-CODE-core-admin-w2b/rpms/RPM-GPG-KEY-qubes-4.3-primary
ref=$1; rel=$2
out=$O/$rel; src=$O/src-$rel
rm -rf "$src" "$out"; mkdir -p "$src" "$out"
git -C $G archive "$ref" | tar -C "$src" -xf -
git -C $G rev-parse "$ref" > "$out/SOURCE_COMMIT"
git -C $G rev-parse "$ref^{tree}" > "$out/SOURCE_TREE"
nice -n 10 podman run --rm --network=host -v "$src":/src:ro,z -v "$out":/out:z -v $KEY:/key.asc:ro,z \
  registry.fedoraproject.org/fedora:41 bash -c "set -euo pipefail
  rpm --import /key.asc
  printf '[qubes-dom0]\nname=Qubes R4.3 dom0\nbaseurl=https://yum.qubes-os.org/r4.3/current/host/fc41\ngpgcheck=1\nrepo_gpgcheck=0\ngpgkey=file:///key.asc\n' > /etc/yum.repos.d/qubes-dom0.repo
  dnf -y -q install rpm-build dnf-plugins-core tar >/dev/null
  cp -a /src /b && cd /b && v=\$(cat version)
  sed -e \"s/@VERSION@/\$v/g\" -e \"s/@BACKEND_VMM@/xen/g\" -e \"s/@CHANGELOG@//\" -e \"s/^Release:.*/Release:\t1.$rel%{dist}/\" rpm_spec/core-dom0.spec.in > /tmp/core-dom0.spec
  if grep -n '@[A-Z_]*@' /tmp/core-dom0.spec; then echo UNEXPANDED_PLACEHOLDER; exit 1; fi
  dnf -y -q builddep /tmp/core-dom0.spec > /out/builddep.log 2>&1 || { echo BUILDDEP_FAILED; tail -20 /out/builddep.log; exit 1; }
  mkdir -p ~/rpmbuild/SOURCES && tar -C / --transform \"s,^b,qubes-core-dom0-\$v,\" -czf ~/rpmbuild/SOURCES/qubes-core-dom0-\$v.tar.gz b
  rpmbuild -bb -D 'dist .fc41' /tmp/core-dom0.spec > /out/rpmbuild.log 2>&1 && echo RPMBUILD_OK || { echo RPMBUILD_FAILED; tail -30 /out/rpmbuild.log; exit 1; }
  find ~/rpmbuild/RPMS -name '*.rpm' ! -name '*debug*' -exec cp {} /out/ \\;
  cd /out && sha256sum *.rpm > SHA256SUMS && cat SHA256SUMS; rpm -q python3 rpm-build | tr '\n' ' '"
rm -rf "$src"
echo "BUILD-DONE $rel $(cat $out/SOURCE_COMMIT)"
