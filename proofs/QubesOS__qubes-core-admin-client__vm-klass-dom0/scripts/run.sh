#!/bin/bash
# Lane IF1: F41 RPMs of v4.3.36 + each fix, and unit tests/lint for upstream main and both PR branches.
set -euo pipefail
B=/srv/e2e/if1/build
cd $B
[ -d cac ] || git clone -q https://github.com/QubesOS/qubes-core-admin-client.git cac
cd cac
git fetch -q $B/if1.bundle vm-klass-dom0:vm-klass-dom0 qvm-device-ls-s-filter:qvm-device-ls-s-filter
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
for b in vm-klass-dom0 qvm-device-ls-s-filter; do
  git checkout -q -B r43-$b v4.3.36
  git cherry-pick -x $b >/dev/null
  echo "r43-$b = $(git rev-parse HEAD) (v4.3.36 + $(git rev-parse --short $b))"
done
git checkout -q --detach origin/main
rm -rf $B/w && mkdir -p $B/w
for ref in r43-vm-klass-dom0 r43-qvm-device-ls-s-filter; do
  ver=$(git show $ref:version)
  case $ref in r43-vm-klass-dom0) rel=1.if1klass;; r43-qvm-device-ls-s-filter) rel=1.if1lss;; esac
  mkdir -p $B/w/rpm-$ref/SOURCES $B/w/rpm-$ref/SPECS
  git archive --format=tar.gz --prefix=qubes-core-admin-client-$ver/ -o $B/w/rpm-$ref/SOURCES/qubes-core-admin-client-$ver.tar.gz $ref
  git show $ref:rpm_spec/qubes-core-admin-client.spec.in | sed -e "s/@VERSION@/$ver/" -e "s/^Release:.*/Release:\t$rel%{?dist}/" -e "s/^@CHANGELOG@$//" > $B/w/rpm-$ref/SPECS/qubes-core-admin-client.spec
done
for ref in origin/main vm-klass-dom0 qvm-device-ls-s-filter; do
  name=src-$(echo $ref | tr / _)
  mkdir -p $B/w/$name && git archive $ref | tar -x -C $B/w/$name
  echo "$name = $(git rev-parse $ref)"
done
podman run --rm -v $B/w:/w:Z -v $B/inner.sh:/inner.sh:ro registry.fedoraproject.org/fedora:41 bash /inner.sh
echo BUILD_AND_TEST_DONE
