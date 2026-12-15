#!/bin/bash
# Full unit suite the way CI's checks:tests job runs it (PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests),
# for one arm, in the Fedora 41 container. usage: full-tests.sh <container> <arm-dir>
set -u
C=$1; ARM=$2
W=/srv/lanes/REV-999-DEDUP/tmp/work
OUT=$W/logs/full; mkdir -p $OUT
{
  echo "# arm $ARM: $(git -C $W/$ARM rev-parse HEAD) dirty=$(git -C $W/$ARM status --short | wc -l)"
  echo "# $(podman exec $C cat /etc/fedora-release); $(podman exec $C python3 --version); $(podman exec $C python3 -m pytest --version 2>&1 | tail -1)"
  echo "# \$ PYTHONPATH=test-packages:~/qubes-core-qrexec ./run-tests -q -rfE -p no:cacheprovider"
} > $OUT/$ARM.txt
podman exec -w /w/$ARM -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec $C \
  nice -n 10 timeout 3000 ./run-tests -q -rfE -p no:cacheprovider >> $OUT/$ARM.txt 2>&1
echo "exit=$?" >> $OUT/$ARM.txt
grep -E '^(FAILED|ERROR) ' $OUT/$ARM.txt | sed -e 's/ - .*//' | sort > $OUT/$ARM.fails
echo "FULL-DONE $ARM $(tail -1 $OUT/$ARM.txt) $(grep -E '[0-9]+ (passed|failed)' $OUT/$ARM.txt | tail -1)"
