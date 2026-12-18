#!/bin/bash
# Build qubes-core-dom0 for an R4.4 (devel) Fedora 41 dom0 from a git ref with the repository's own spec
# (rpm_spec/core-dom0.spec.in) in a fresh Fedora 41 container; build dependencies Fedora does not ship come
# from the Qubes devel dom0 repository, checked with the Qubes devel key. Same method as PERF-855-BEN's
# build-core-dom0-r44.sh. usage: build-core-dom0.sh <git-ref> <release-suffix>
set -euo pipefail
S=/srv/lanes/PERF-QUBESD-START-MORE-20261218
REPO=$S/src/qubes-core-admin
KEY=/srv/lanes/PERF-855-BEN/rpms44/RPM-GPG-KEY-qubes-devel.asc
ref=$1; rel=$2
out=$S/rpms/$rel; src=$S/rpms/src-$rel
rm -rf "$src" "$out"; mkdir -p "$src" "$out"
git -C "$REPO" archive "$ref" | tar -C "$src" -xf -
git -C "$REPO" rev-parse "$ref" > "$out/SOURCE_COMMIT"
nice -n 10 podman run --rm --network=host -v "$src":/src:ro,z -v "$out":/out:z -v "$KEY":/key.asc:ro,z \
  registry.fedoraproject.org/fedora:41 bash -c "set -euo pipefail
  rpm --import /key.asc
  printf '[qubes-dom0]\nname=Qubes devel dom0\nbaseurl=https://yum.qubes-os.org/rdevel/current-testing/host/fc41\ngpgcheck=1\nrepo_gpgcheck=0\ngpgkey=file:///key.asc\n' > /etc/yum.repos.d/qubes-dom0.repo
  dnf -y -q install rpm-build dnf-plugins-core tar >/dev/null
  cp -a /src /b && cd /b && v=\$(cat version)
  sed -e \"s/@VERSION@/\$v/g\" -e \"s/@BACKEND_VMM@/xen/g\" -e \"s/@CHANGELOG@//\" -e \"s/^Release:.*/Release:\t1.$rel%{dist}/\" rpm_spec/core-dom0.spec.in > /tmp/core-dom0.spec
  if grep -n '@[A-Z_]*@' /tmp/core-dom0.spec; then echo UNEXPANDED_PLACEHOLDER; exit 1; fi
  dnf -y -q builddep /tmp/core-dom0.spec > /out/builddep.log 2>&1 || { echo BUILDDEP_FAILED; tail -20 /out/builddep.log; exit 1; }
  mkdir -p ~/rpmbuild/SOURCES && tar -C / --transform \"s,^b,qubes-core-dom0-\$v,\" -czf ~/rpmbuild/SOURCES/qubes-core-dom0-\$v.tar.gz b
  rpmbuild -bb -D 'dist .fc41' /tmp/core-dom0.spec > /out/rpmbuild.log 2>&1 && echo RPMBUILD_OK || { echo RPMBUILD_FAILED; tail -30 /out/rpmbuild.log; exit 1; }
  find ~/rpmbuild/RPMS -name '*.rpm' ! -name '*debug*' -exec cp {} /out/ \\;
  cd /out && sha256sum *.rpm > SHA256SUMS && cat SHA256SUMS; rpm -q python3 rpm-build 2>&1 | tr '\n' ' '"
rm -rf "$src"
echo "BUILD-DONE $rel $(cat "$out/SOURCE_COMMIT")"
