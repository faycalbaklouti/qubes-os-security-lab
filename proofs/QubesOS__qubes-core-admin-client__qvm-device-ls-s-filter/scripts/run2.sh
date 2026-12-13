#!/bin/bash
# Lane IF1: continue after the 4.3 cherry-picks (see run.sh)
set -euo pipefail
B=/srv/e2e/if1/build
cd $B/cac
export GIT_COMMITTER_NAME=faycalbaklouti GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
python3 $B/resolve.py
git add qubesadmin/tests/tools/qvm_device.py
GIT_EDITOR=true git cherry-pick --continue >/dev/null
echo "r43-qvm-device-ls-s-filter = $(git rev-parse HEAD) (v4.3.36 + $(git rev-parse --short qvm-device-ls-s-filter), test conflict resolved: main-only test_006 dropped)"
git diff v4.3.36 r43-qvm-device-ls-s-filter --stat
git checkout -q --detach origin/main
rm -rf $B/w && mkdir -p $B/w
for ref in r43-vm-klass-dom0 r43-qvm-device-ls-s-filter; do
  ver=$(git show $ref:version)
  case $ref in r43-vm-klass-dom0) rel=1.if1klass;; r43-qvm-device-ls-s-filter) rel=1.if1lss;; esac
  mkdir -p $B/w/rpm-$ref/SOURCES $B/w/rpm-$ref/SPECS
  git archive --format=tar.gz --prefix=qubes-core-admin-client-$ver/ -o $B/w/rpm-$ref/SOURCES/qubes-core-admin-client-$ver.tar.gz $ref
  git show $ref:rpm_spec/qubes-core-admin-client.spec.in | sed -e "s/@VERSION@/$ver/" -e "s/^Release:.*/Release:\t$rel%{?dist}/" -e "s/^@CHANGELOG@$//" > $B/w/rpm-$ref/SPECS/qubes-core-admin-client.spec
done
for ref in origin/main vm-klass-dom0 qvm-device-ls-s-filter r43-vm-klass-dom0 r43-qvm-device-ls-s-filter v4.3.36; do
  name=src-$(echo $ref | tr / _)
  mkdir -p $B/w/$name && git archive $ref | tar -x -C $B/w/$name
  echo "$name = $(git rev-parse $ref^{commit})"
done
podman run --rm -v $B/w:/w:Z -v $B/inner.sh:/inner.sh:ro registry.fedoraproject.org/fedora:41 bash /inner.sh
echo BUILD_AND_TEST_DONE
