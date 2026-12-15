#!/bin/bash
# Full unit suite as CI's ./run-tests runs it (pytest over qubes/tests, QUBES_TEST=1), for main, commit 1 and commit 2.
# Same container for every arm; failures caused by the container (no LVM pool, no dom0) must be identical in all arms.
set -u
W=/srv/lanes/REBASE-1006/work
for arm in main c1 c2; do
  echo "===== arm $arm: $(git -C $W/wt/$arm rev-parse --short HEAD) $(git -C $W/wt/$arm status --short | tr '\n' ' ')"
  podman exec -w /w/wt/$arm -e QUBES_TEST=1 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc41 \
    timeout 3000 python3 -m pytest -q -p no:cacheprovider -rfE --continue-on-collection-errors --ignore=qubes/tests/integ qubes/tests \
    > $W/full-tests-$arm.txt 2>&1
  echo "exit=$?"; tail -1 $W/full-tests-$arm.txt
  grep -E '^(FAILED|ERROR) ' $W/full-tests-$arm.txt | sed -e 's/ - .*//' | sort > $W/full-tests-$arm.fails
  echo "failed/error tests: $(wc -l < $W/full-tests-$arm.fails)"
done
echo "===== failures only on c1:"; comm -13 $W/full-tests-main.fails $W/full-tests-c1.fails
echo "===== failures only on c2:"; comm -13 $W/full-tests-main.fails $W/full-tests-c2.fails
echo "===== failures only on main:"; comm -23 $W/full-tests-main.fails $W/full-tests-c2.fails
echo FULL-TESTS-DONE
