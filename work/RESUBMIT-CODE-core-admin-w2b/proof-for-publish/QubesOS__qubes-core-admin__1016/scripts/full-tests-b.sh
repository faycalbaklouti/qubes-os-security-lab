#!/bin/bash
# Full unit suite the way CI's checks:tests job runs it (PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests),
# for one worktree, in the Fedora 41 container. usage: full-tests.sh <worktree-name>
set -u
ARM=$1
S=<workdir>
C=f41-test
OUT=$S/logs/full-b; mkdir -p $OUT
{
  echo "# arm $ARM: $(git -C $S/wt/$ARM rev-parse HEAD) dirty=$(git -C $S/wt/$ARM status --short | wc -l)"
  echo "# $(podman exec $C cat /etc/fedora-release); $(podman exec $C python3 --version); $(podman exec $C python3 -m pytest --version 2>&1 | tail -1)"
  echo "# \$ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider"
} > $OUT/$ARM.txt
podman exec -w /w/$ARM -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
  nice -n 10 timeout 3000 ./run-tests -q -rfE -p no:cacheprovider >> $OUT/$ARM.txt 2>&1
echo "exit=$?" >> $OUT/$ARM.txt
grep -E '^(FAILED|ERROR) ' $OUT/$ARM.txt | sed -e 's/ - .*//' | sort > $OUT/$ARM.fails
rm -rf $S/wt/$ARM/.coverage $S/wt/$ARM/test-packages/qubes.egg-info
echo "FULL-DONE $ARM $(tail -1 $OUT/$ARM.txt) $(grep -E '[0-9]+ (passed|failed)' $OUT/$ARM.txt | tail -1) fails=$(wc -l < $OUT/$ARM.fails)"
