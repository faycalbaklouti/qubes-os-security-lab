#!/bin/bash
# IF10-6829-REWORK: build qubes-core-dom0 4.3.53 RPMs the way it ships (rpmbuild from the repo spec, Fedora 41 like dom0)
#   fix:    v4.3.53 + the fix (net.py hunk as on main; the app.py hunk goes into 4.3.53's default_netvm handler)
#   revert: fix + git revert of it (its tree must equal v4.3.53)
#   held:   v4.3.53 + the held commit 4d7b3a58
set -e
cd /w
R=/w/qubes-core-admin
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
mkdir -p /w/rpms /w/logs
echo "== build $(date -u +%FT%TZ) $(rpm -q rpm-build python3 python3-sphinx | tr '\n' ' ')"
build() { # $1 release
  local V r rel=$1 top=/w/rpmbuild-$1
  V=$(cat version)
  rm -rf $top; mkdir -p $top/SOURCES $top/SPECS
  git archive --prefix=qubes-core-dom0-$V/ -o $top/SOURCES/qubes-core-dom0-$V.tar.gz HEAD
  sed -e "s/@VERSION@/$V/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t$rel%{dist}/" -e "s/@CHANGELOG@//" \
    rpm_spec/core-dom0.spec.in > $top/SPECS/core-dom0.spec
  if rpmbuild --define "_topdir $top" --nodeps -bb $top/SPECS/core-dom0.spec > /w/logs/rpmbuild-$rel.log 2>&1; then
    echo "  RPMBUILD_OK $rel"
  else
    echo "  RPMBUILD_FAILED $rel"; tail -30 /w/logs/rpmbuild-$rel.log; exit 1
  fi
  r=$(ls $top/RPMS/noarch/qubes-core-dom0-[0-9]*.rpm)
  cp $r /w/rpms/
  sha256sum /w/rpms/$(basename $r) | sed 's/^/  /'
  echo "  in the RPM: net.py check_netvm_change=$(rpm2cpio $r | cpio -i --to-stdout --quiet './usr/lib/python3*/site-packages/qubes/vm/mix/net.py' | grep -c 'def check_netvm_change'), refusal message lines=$(rpm2cpio $r | cpio -i --to-stdout --quiet './usr/lib/python3*/site-packages/qubes/vm/mix/net.py' | grep -c 'network card would stay'), app.py first pass=$(rpm2cpio $r | cpio -i --to-stdout --quiet './usr/lib/python3*/site-packages/qubes/app.py' | grep -c 'vm.check_netvm_change(newvalue)')"
  rm -rf $top
}
git -C $R worktree prune
rm -rf /w/bt; git -C $R worktree add -q --detach /w/bt v4.3.53
cd /w/bt
echo "### fix: $(git -C $R log -1 --format='%h %s' fix/hvm-stubdom-netvm-change) applied to v4.3.53 ($(git rev-parse --short HEAD))"
git -C $R diff origin/main fix/hvm-stubdom-netvm-change -- qubes/vm/mix/net.py | git apply --index
python3 /w/scripts/backport-app.py qubes/app.py
git add qubes/app.py
git commit -q --no-gpg-sign -m "vm/net: refuse netvm change while an HVM's emulated NIC is in use (applied to v4.3.53 for the live test)"
git -C $R branch -f backport-6829-v4.3.53 HEAD
git format-patch -1 --stdout HEAD > /w/logs/backport-v4.3.53.patch
echo "  added and removed lines, main commit vs the v4.3.53 version (net.py, app.py):"
if diff <(git -C $R diff origin/main fix/hvm-stubdom-netvm-change -- qubes/vm/mix/net.py qubes/app.py | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)') \
        <(git diff HEAD~1 HEAD -- qubes/vm/mix/net.py qubes/app.py | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)'); then
  echo "  identical"
fi
git diff --stat HEAD~1 HEAD | sed 's/^/  /'
build 2.if10rwfix
echo "### revert: git revert of the v4.3.53 version of the fix"
git revert --no-edit HEAD >/dev/null
echo "  tree vs v4.3.53: [$(git diff --stat v4.3.53 | tail -1)] (empty = identical)"
build 3.if10rwrevert
echo "### held: v4.3.53 + cherry-pick of $(git -C $R log -1 --format='%h %s' held/fix/hvm-stubdom-netvm-change)"
git checkout -q --detach v4.3.53
git cherry-pick held/fix/hvm-stubdom-netvm-change >/dev/null && echo "  cherry-pick: clean"
git diff --stat v4.3.53 | sed 's/^/  /'
build 4.if10rwheld
cd /w; git -C $R worktree remove --force /w/bt
ls -la /w/rpms
echo "== build end $(date -u +%FT%TZ)"
