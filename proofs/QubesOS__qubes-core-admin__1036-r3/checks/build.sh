#!/bin/bash
# RESUBMIT-V3-core-admin: qubes-core-dom0 for the lab, from tag v4.3.53 plus the three commits of the PR branch
set -u
B=/srv/lanes/RESUBMIT-V3-core-admin/work/build; S=/srv/lanes/RESUBMIT-V3-core-admin/work/qubes-core-admin; IMG=a9daf8f99b68
rm -rf $B/rpmbuild; mkdir -p $B/rpmbuild/SOURCES $B/rpmbuild/SPECS $B/stock $B/logs
cd $S
echo "== $(date -u +%FT%TZ) $(hostname) image $IMG; branch rv3ca-rel $(git rev-parse rv3ca-rel) on v4.3.53 $(git rev-parse 'v4.3.53^{commit}')"
git log --format='%h %an <%ae> %s' v4.3.53..rv3ca-rel
V=$(git show rv3ca-rel:version)
git archive --prefix=qubes-core-dom0-$V/ rv3ca-rel | gzip -n > $B/rpmbuild/SOURCES/qubes-core-dom0-$V.tar.gz
git show rv3ca-rel:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/$V/g" -e "s/@BACKEND_VMM@/xen/g" -e "/@CHANGELOG@/d" -e "s/^Release:.*/Release:\t4.rv3ca%{dist}/" > $B/rpmbuild/SPECS/core-dom0.spec
grep -n "^Release\|^Version" $B/rpmbuild/SPECS/core-dom0.spec
podman run --rm --network none -v $B/rpmbuild:/rpmbuild:Z $IMG bash -c 'rpmbuild --nodeps --define "_topdir /rpmbuild" -bb /rpmbuild/SPECS/core-dom0.spec > /rpmbuild/rpmbuild.log 2>&1; echo "rpmbuild rc=$?"; tail -n 4 /rpmbuild/rpmbuild.log; ls /rpmbuild/RPMS/noarch/'
sha256sum $B/rpmbuild/RPMS/noarch/*.rpm
cd $B/stock
[ -f qubes-core-dom0-4.3.53-1.fc41.noarch.rpm ] || curl -sS -fLO https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
sha256sum qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
echo "== build end $(date -u +%FT%TZ)"
