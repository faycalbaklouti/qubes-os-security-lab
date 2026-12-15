#!/bin/bash
# test_006_auto_expire_rules depends on two 3 s sleeps around a 5 s expiry. Run it N times on a loaded host and
# record the load average, to see whether the one-second margins hold.
# usage: repeat-test006.sh [N]   (on the lane host; runs in the Fedora 41 container, pytest without coverage)
set -u
N=${1:-30}
W=/srv/lanes/REV-999-DEDUP/tmp/work
pass=0; fail=0
echo "host load at start: $(cut -d' ' -f1-3 /proc/loadavg) on $(nproc) CPUs; commit $(git -C $W/rev rev-parse HEAD); $(date -u +%FT%TZ)"
for i in $(seq $N); do
  out=$(podman exec -w /w/rev -e QUBES_TEST_SKIP_DEP=1 -e PYTHONPATH=test-packages:/opt/qubes-core-qrexec rev999-fc41 \
    timeout 120 python3 -m pytest -q -p no:cacheprovider qubes/tests/firewall.py -k test_006_auto_expire_rules 2>&1 | grep -E '[0-9]+ (passed|failed)' | tail -1)
  case "$out" in *"1 passed"*) pass=$((pass+1));; *) fail=$((fail+1)); echo "run $i: $out";; esac
done
echo "test_006_auto_expire_rules: $pass passed, $fail failed of $N runs; host load at end: $(cut -d' ' -f1-3 /proc/loadavg); $(date -u +%FT%TZ)"
echo REPEAT-DONE
