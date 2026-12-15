#!/bin/bash
# Full unit suite the way CI's checks:tests job runs it (PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests),
# for one run, in the Fedora 41 container. usage: full-tests.sh <container> <run-dir>
set -u
C=$1; RUN=$2
W=/work
OUT=$W/logs/full; mkdir -p $OUT
{
  echo "# run $RUN: $(git -C $W/$RUN rev-parse HEAD) dirty=$(git -C $W/$RUN status --short | wc -l)"
  echo "# $(podman exec $C cat /etc/fedora-release); $(podman exec $C python3 --version); $(podman exec $C python3 -m pytest --version 2>&1 | tail -1)"
  echo "# \$ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider"
} > $OUT/$RUN.txt
podman exec -w /w/$RUN -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
  nice -n 10 timeout 3000 ./run-tests -q -rfE -p no:cacheprovider >> $OUT/$RUN.txt 2>&1
echo "exit=$?" >> $OUT/$RUN.txt
grep -E '^(FAILED|ERROR) ' $OUT/$RUN.txt | sed -e 's/ - .*//' | sort > $OUT/$RUN.fails
echo "FULL-DONE $RUN $(tail -1 $OUT/$RUN.txt) $(grep -E '[0-9]+ (passed|failed)' $OUT/$RUN.txt | tail -1)"
