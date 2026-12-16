#!/bin/bash
# build qubes-core-dom0 RPMs for main and the #1006 branch, the same method as REBASE-1006 (rpmbuild of the spec, Fedora 41)
set -euo pipefail
W=/srv/lanes/RESUBMIT-V3-core-admin-3/work; OUT=$W/rpms1006; mkdir -p $OUT
podman rm -f rv3ca3-rpm >/dev/null 2>&1 || true
podman run -d --name rv3ca3-rpm -v $W:/w:Z registry.fedoraproject.org/fedora:41 sleep infinity
spec=$(git -C $W/wt1006b show HEAD:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/4.4.1/" -e "s/@BACKEND_VMM@/xen/" -e "s/@CHANGELOG@//")
echo "$spec" > $OUT/deps.spec
cp /srv/lanes/REBASE-1006/work/libvirt-build/qubes-release-4.3-signing-key.asc $W/rpms1006/ 2>/dev/null || cp $(find /srv/lanes/REBASE-1006/work -name qubes-release-4.3-signing-key.asc | head -1) $W/rpms1006/
podman exec rv3ca3-rpm bash -c 'printf "[qubes-r4.3-host]\nname=Qubes R4.3 host\nbaseurl=https://yum.qubes-os.org/r4.3/current/host/fc41\ngpgcheck=1\ngpgkey=file:///w/rpms1006/qubes-release-4.3-signing-key.asc\n" > /etc/yum.repos.d/q.repo'
podman exec rv3ca3-rpm bash -c 'dnf -y -q install rpm-build dnf-plugins-core git-core >/dev/null && dnf -y -q builddep /w/rpms1006/deps.spec >/dev/null' 
for pair in "rv4pr:r1006v4" "rv4prfix:t1006fix-pr"; do
  TAG=${pair%%:*}; REF=${pair#*:}
  VER=$(git -C $W/wt1006b show $REF:version)
  B=$W/rpmbuild1006/$TAG; rm -rf $B; mkdir -p $B/SOURCES $B/SPECS $OUT/$TAG
  git -C $W/wt1006b archive --prefix=qubes-core-dom0-$VER/ -o $B/SOURCES/qubes-core-dom0-$VER.tar.gz $REF
  git -C $W/wt1006b show $REF:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/$VER/" -e "s/@BACKEND_VMM@/xen/" \
    -e "s/^Release:.*/Release:\t1.$TAG%{dist}/" -e "s/@CHANGELOG@//" > $B/SPECS/core-dom0.spec
  grep -n '@[A-Z_]*@' $B/SPECS/core-dom0.spec && { echo unexpanded; exit 1; }
  echo "$REF $(git -C $W/wt1006b rev-parse $REF) tree $(git -C $W/wt1006b rev-parse $REF^{tree})" > $OUT/$TAG/SOURCE_COMMIT
  podman exec rv3ca3-rpm rpmbuild -bb -D "_topdir /w/rpmbuild1006/$TAG" -D "dist .fc41" /w/rpmbuild1006/$TAG/SPECS/core-dom0.spec > $OUT/$TAG/build.log 2>&1 || { tail -30 $OUT/$TAG/build.log; exit 1; }
  cp $B/RPMS/noarch/qubes-core-dom0-$VER-*.rpm $OUT/$TAG/
  rm -rf $B
  (cd $OUT/$TAG && sha256sum *.rpm)
done
podman rm -f rv3ca3-rpm >/dev/null
echo BUILD-DONE
