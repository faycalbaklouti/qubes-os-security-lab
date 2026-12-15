#!/bin/bash
# The commit backported to release4.3: on the v4.3.53 tag (the package that was tested live) and on the release4.3
# head. For each: the touched test modules with the change, and with the change's tests on unchanged code.
# usage: release43.sh (on the host; tests run in the Fedora 41 container with release4.3's ./run-tests, which uses qubes.tests.run)
set -u
W=/srv/lanes/REV-999-DEDUP/tmp/work
C=rev999-fc41-b
run() { podman exec -w /w/$1 -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
  timeout 900 ./run-tests qubes.tests.firewall qubes.tests.vm.mix.net 2>&1 | grep -E '^(FAIL|ERROR): |^Ran |^OK|^FAILED'; }
for wt in bp4353 bp43head; do
  base=$(git -C $W/$wt rev-parse HEAD~1)
  echo "===== $wt: $(git -C $W/$wt log -1 --format='%H %s') on $(git -C $W/$wt describe --tags --always HEAD~1) (version $(git -C $W/$wt show HEAD:version))"
  echo "--- with the change"; run $wt
  echo "--- the change's tests on unchanged code ($base)"
  git -C $W/$wt show $base:qubes/firewall.py > $W/$wt/qubes/firewall.py
  git -C $W/$wt show $base:qubes/vm/mix/net.py > $W/$wt/qubes/vm/mix/net.py
  run $wt
  git -C $W/$wt checkout -q -- qubes/firewall.py qubes/vm/mix/net.py
  rm -rf $W/$wt/test-packages/qubes.egg-info $W/$wt/.coverage
  echo "tree clean again: $(git -C $W/$wt status --short | wc -l) changed files"
done
echo RELEASE43-DONE
