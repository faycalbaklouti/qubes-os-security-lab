#!/bin/bash
# usage: build-rpm.sh <pr number> [branch]
# Build qubes-core-dom0 the way it ships (rpmbuild with the repository's spec, Fedora 41 like dom0):
# release4.3 (version 4.3.55) plus the commit of rcca/<pr>. Git runs here, rpmbuild in the container.
set -eu
n=$1; branch=${2:-rcca/$n}
W=/srv/lanes/RESUBMIT-CODE-core-admin/work
R=$W/qubes-core-admin
B=/var/tmp/rcca-build/$n
OUT=$W/live/rpms
LOGS=$W/live/build-$n
BASE=$(git -C "$R" rev-parse origin/release4.3)
export GIT_AUTHOR_NAME=faycalbaklouti GIT_AUTHOR_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
git -C "$R" worktree remove --force "$B/src" 2>/dev/null || true
rm -rf "$B" "$LOGS"; mkdir -p "$B/top/SOURCES" "$B/top/SPECS" "$OUT" "$LOGS"
git -C "$R" worktree add -q --detach "$B/src" "$BASE"
cd "$B/src"
echo "== build for #$n $(date -u +%FT%TZ) host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id)"
echo "base: release4.3 $BASE (version $(cat version))"
echo "commit on main: $(git -C "$R" log -1 --format='%H %s' "$branch") tree $(git -C "$R" rev-parse "$branch^{tree}")"
if git -c commit.gpgsign=false cherry-pick "$branch" >/dev/null 2>&1; then
  echo "cherry-pick onto release4.3: clean"
else
  conflicted=$(git diff --name-only --diff-filter=U)
  echo "cherry-pick onto release4.3: conflict in: $(echo $conflicted)"
  for f in $conflicted; do
    case $f in
      qubes/tests/*) git checkout --ours -- "$f"; git add "$f" ;;
      *) echo "conflict outside the tests, stopping"; exit 1 ;;
    esac
  done
  git -c commit.gpgsign=false -c core.editor=true cherry-pick --continue >/dev/null
  echo "the conflicting test files stay at their release4.3 version; the non-test files merged cleanly"
fi
a=$(git -C "$R" diff "$branch~1" "$branch" -- qubes ':!qubes/tests' | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | sha256sum | cut -c1-16)
b=$(git diff HEAD~1 HEAD -- qubes ':!qubes/tests' | grep -E '^[-+]' | grep -vE '^(\+\+\+|---)' | sha256sum | cut -c1-16)
echo "added and removed non-test lines: main commit $a, release4.3 version $b: $([ "$a" = "$b" ] && echo identical || echo DIFFERENT)"
git diff --stat HEAD~1 HEAD | sed 's/^/  /'
git format-patch -1 --stdout HEAD > "$LOGS/applied-to-release4.3.patch"
V=$(cat version)
git archive --prefix="qubes-core-dom0-$V/" -o "$B/top/SOURCES/qubes-core-dom0-$V.tar.gz" HEAD
sed -e "s/@VERSION@/$V/" -e "s/@BACKEND_VMM@/xen/" -e "s/^Release:.*/Release:\t1.rcca$n%{dist}/" -e "s/@CHANGELOG@//" \
  rpm_spec/core-dom0.spec.in > "$B/top/SPECS/core-dom0.spec"
podman run --rm --network=none -v "$B/top":/top:Z localhost/rcca-f41-rpm bash -c \
  'rpm -q rpm-build python3 python3-sphinx | tr "\n" " "; rpmbuild --define "_topdir /top" --nodeps -bb /top/SPECS/core-dom0.spec > /top/rpmbuild.log 2>&1; echo "rpmbuild exit=$?"'
cp "$B/top/rpmbuild.log" "$LOGS/rpmbuild.log"
r=$(ls "$B"/top/RPMS/noarch/qubes-core-dom0-[0-9]*.rpm)
cp "$r" "$OUT/"
f=$OUT/$(basename "$r")
echo "package: $(basename "$f") sha256 $(sha256sum "$f" | cut -d' ' -f1)"
x=$(mktemp -d); (cd "$x" && rpm2cpio "$f" | cpio -idm --quiet 2>/dev/null)
P=$(cd "$x" && ls -d usr/lib/python3*/site-packages/qubes)
for p in $(git diff --name-only HEAD~1 HEAD -- qubes ':!qubes/tests'); do
  echo "  in the package: $p sha256 $(sha256sum "$x/$P/${p#qubes/}" | cut -c1-16), in the patched tree $(sha256sum "$p" | cut -c1-16), in release4.3 $(git show "$BASE:$p" | sha256sum | cut -c1-16)"
done
s=$(mktemp -d); (cd "$s" && rpm2cpio "$OUT/qubes-core-dom0-4.3.55-1.fc41.noarch.rpm" | cpio -idm --quiet 2>/dev/null)
echo "files that differ between this package and the signed 4.3.55-1 package (outside __pycache__):"
diff -rq "$s" "$x" 2>/dev/null | grep -v __pycache__ | sed "s|$s|signed|g; s|$x|built|g; s/^/  /" || true
rm -rf "$x" "$s"
cd "$W"; git -C "$R" worktree remove --force "$B/src"; rm -rf "$B"
echo "== build end $(date -u +%FT%TZ)"
