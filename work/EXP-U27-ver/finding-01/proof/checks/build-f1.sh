#!/bin/bash
# EXP-U27-ver: branches, unit arms and RPM for the reviewed finding-01 fix (Fedora 41 container, no network inside)
set -u
W=/srv/qubes-lab/runs/EXP-U27-ver; B=$W/build; IMG=localhost/track-c-8481-f41:latest
mkdir -p $B/logs $B/wt; cd $B
echo "== $(date -u +%FT%TZ) $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) image $IMG $(podman image inspect $IMG --format '{{.Id}}' | cut -c1-12)"
[ -d src/.git ] || git clone -q https://github.com/QubesOS/qubes-core-admin.git src
cd src
git fetch -q --tags origin '+refs/heads/*:refs/remotes/origin/*'
git fetch -q origin pull/999/head:pr999
git config user.name faycalbaklouti; git config user.email 133955468+faycalbaklouti@users.noreply.github.com
git config commit.gpgsign false
MAIN=$(git rev-parse origin/main); echo "origin/main $MAIN; v4.3.53 $(git rev-parse 'v4.3.53^{commit}'); pr999 $(git rev-parse pr999)"
git checkout -q -f -B f1-main $MAIN && python3 $W/apply-f1.py all && git add -A && git commit -q -F $W/f1-commit-msg.txt
FIX=$(git rev-parse HEAD); echo "fix commit on main: $FIX"; git show --stat --format='%an <%ae>%n%s' HEAD | head -8
git checkout -q -f -B f1-testonly $MAIN && python3 $W/apply-f1.py test && git add -A && git commit -q -m "arm 1: main + only the new test (not for upstream)"
git checkout -q -f -B f1-rel v4.3.53 && git cherry-pick $FIX > /dev/null && echo "cherry-pick onto v4.3.53: clean, $(git rev-parse HEAD)"
git checkout -q -f -B f1-on-999 pr999 && git cherry-pick $FIX > /dev/null && echo "cherry-pick onto #999 head: clean, $(git rev-parse HEAD)"
git checkout -q -f -B f1-999-testonly pr999 && python3 $W/apply-f1.py test && git add -A && git commit -q -m "#999 head + only the new test (not for upstream)"
git checkout -q -f f1-main
echo "--- changed lines identical on main and on v4.3.53:"
diff <(git show f1-main --format= -- qubes/api/internal.py | grep '^[+-]' | grep -v '^[+-][+-]') <(git show f1-rel --format= -- qubes/api/internal.py | grep '^[+-]' | grep -v '^[+-][+-]') && echo IDENTICAL_HUNK
git format-patch -1 f1-main -o $B/patch-main > /dev/null; git format-patch -1 f1-rel -o $B/patch-rel > /dev/null
git bundle create $B/qubes-core-admin-expire-on-resume.bundle $MAIN..f1-main 2>/dev/null
for br in f1-main f1-testonly f1-rel f1-on-999 f1-999-testonly; do rm -rf $B/wt/$br; mkdir -p $B/wt/$br; git archive $br | tar -x -C $B/wt/$br; done
rm -rf $B/wt/main; mkdir -p $B/wt/main; git archive $MAIN | tar -x -C $B/wt/main
unit() { # label dir modules...
  local label=$1 dir=$2; shift 2
  echo "== unit arm: $label"
  podman run --rm --network none -v $B/wt/$dir:/src $IMG bash -c "cd /src && PYTHONPATH=test-packages:. python3 -m unittest $* 2>&1 | tail -n 12"
}
unit "1: main + only the new test (must fail)" f1-testonly qubes.tests.api_internal
unit "2: main + fix (must pass)" f1-main qubes.tests.api_internal
unit "2b: main + fix, firewall model tests" f1-main qubes.tests.firewall
unit "3: fix on v4.3.53 (the tree of the lab package)" f1-rel qubes.tests.api_internal
unit "4: #999 head + only the new test (must fail)" f1-999-testonly qubes.tests.api_internal
unit "5: #999 head + fix (must pass)" f1-on-999 qubes.tests.api_internal
echo "== black/pylint availability in the image"; podman run --rm --network none $IMG bash -c 'rpm -q black python3-pylint 2>&1 | tr "\n" " "; echo'
echo "== rpm build (v4.3.53 + fix)"
V=$(git show f1-rel:version); T=$B/rpmbuild; rm -rf $T; mkdir -p $T/SOURCES $T/SPECS
git archive --prefix=qubes-core-dom0-$V/ f1-rel | gzip -n > $T/SOURCES/qubes-core-dom0-$V.tar.gz
git show f1-rel:rpm_spec/core-dom0.spec.in | sed -e "s/@VERSION@/$V/g" -e "s/@BACKEND_VMM@/xen/g" -e "/@CHANGELOG@/d" -e "s/^Release:.*/Release:\t3.u27v%{dist}/" > $T/SPECS/core-dom0.spec
grep -n "^Release\|^Version" $T/SPECS/core-dom0.spec
podman run --rm --network none -v $T:/rpmbuild $IMG bash -c 'rpmbuild --nodeps --define "_topdir /rpmbuild" -bb /rpmbuild/SPECS/core-dom0.spec > /rpmbuild/rpmbuild.log 2>&1; echo "rpmbuild rc=$?"; tail -n 6 /rpmbuild/rpmbuild.log; ls -la /rpmbuild/RPMS/noarch/ 2>&1'
sha256sum $T/RPMS/noarch/*.rpm 2>&1
echo "== stock package from the Qubes repository (for the revert arm)"
mkdir -p $B/stock; cd $B/stock
[ -f qubes-core-dom0-4.3.53-1.fc41.noarch.rpm ] || curl -sS -fLO https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
sha256sum qubes-core-dom0-4.3.53-1.fc41.noarch.rpm
echo "== build end $(date -u +%FT%TZ)"
