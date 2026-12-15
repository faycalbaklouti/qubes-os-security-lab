#!/bin/bash
# Builds qubes-desktop-linux-manager 4.3.26 + the PR 365 revision as an RPM
# (release 1.w2r365.fc41) for the live test on Qubes OS 4.3.2.
set -euo pipefail
W=/srv/lanes/RESUBMIT-CODE-desktop-linux-manager-w2/work
TOP=$W/rpmbuild; rm -rf $TOP; mkdir -p $TOP/{SOURCES,SPECS,BUILD,RPMS,SRPMS}
cd $W/wtbp365
ver=$(tr -d '\n ' < version)
git archive --prefix=qubes-desktop-linux-manager-$ver/ HEAD | gzip > $TOP/SOURCES/qubes-desktop-linux-manager-$ver.tar.gz
sed -e "s/@VERSION@/$ver/g" -e "s/@CHANGELOG@//" -e "s/^\(Release:[[:space:]]*\)1%/\11.w2r365%/" \
    rpm_spec/qubes-desktop-linux-manager.spec.in > $TOP/SPECS/p.spec
if grep -n '@[A-Z_]*@' $TOP/SPECS/p.spec; then echo "unreplaced placeholder"; exit 1; fi
echo "source: $(git rev-parse HEAD) tree $(git rev-parse HEAD^{tree}) on $(git describe --tags HEAD~1)"
podman run --rm -v $TOP:/top registry.fedoraproject.org/fedora:41 bash -c '
  set -e
  dnf install -y -q rpm-build dnf-plugins-core >/dev/null
  dnf builddep -y -q /top/SPECS/p.spec >/dev/null
  rpmbuild --define "_topdir /top" -bb /top/SPECS/p.spec > /top/build.log 2>&1 || { tail -30 /top/build.log; exit 1; }
  tail -3 /top/build.log'
find $TOP/RPMS -name '*.rpm' -exec sha256sum {} \;
