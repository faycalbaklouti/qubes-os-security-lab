#!/bin/bash
# IF10: build qubes-core-dom0 4.3.53 + the #6829 guard the way it ships (rpmbuild from the repo spec), Fedora 41
set -e
cd /w
echo "== build $(date -u +%FT%TZ) $(rpm -q rpm-build python3 python3-sphinx | tr '\n' ' ')"
rm -rf rpmbuild; mkdir -p rpmbuild/SOURCES rpmbuild/SPECS
git -C qubes-core-admin worktree prune
rm -rf wt-4353; git -C qubes-core-admin worktree add -q --detach /w/wt-4353 v4.3.53
cd wt-4353
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
if git cherry-pick fix/hvm-stubdom-netvm-change >/dev/null 2>&1; then echo "cherry-pick onto v4.3.53: clean"; else
  git cherry-pick --abort; echo "cherry-pick onto v4.3.53: conflict, applying the net.py hunk only"
  git show fix/hvm-stubdom-netvm-change -- qubes/vm/mix/net.py | git apply -3 && git commit -q -am "vm/net: refuse netvm change while an HVM's emulated NIC is in use (net.py part)"; fi
git log -3 --format='%h %s'
git diff v4.3.53 --stat
V=$(cat version)
git archive --prefix=qubes-core-dom0-$V/ -o /w/rpmbuild/SOURCES/qubes-core-dom0-$V.tar.gz HEAD
sed -e "s/@VERSION@/$V/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t2.if10%{dist}/" -e "s/@CHANGELOG@//" rpm_spec/core-dom0.spec.in > /w/rpmbuild/SPECS/core-dom0.spec
cd /w
rpmbuild --define "_topdir /w/rpmbuild" --nodeps -bb rpmbuild/SPECS/core-dom0.spec > /w/logs/rpmbuild-6829.log 2>&1 && echo RPMBUILD_OK || { echo RPMBUILD_FAILED; tail -30 /w/logs/rpmbuild-6829.log; }
ls -la rpmbuild/RPMS/noarch/ 2>/dev/null
for r in rpmbuild/RPMS/noarch/qubes-core-dom0-[0-9]*.rpm; do sha256sum $r; rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' $r; rpm2cpio $r | cpio -i --to-stdout --quiet './usr/lib/python3*/site-packages/qubes/vm/mix/net.py' 2>/dev/null | grep -n "emulated network card would stay" ; done
git -C qubes-core-admin worktree remove --force /w/wt-4353
echo "== build end $(date -u +%FT%TZ)"
