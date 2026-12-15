#!/bin/bash
# Unit reruns on the revised commit, chain 1 (container rev999-fc41): the revert check, then the whole suite.
# usage: round2-s1.sh   (on the lane host; the lock keeps two ./run-tests out of the same tree, they share .coverage)
set -u
W=/srv/lanes/REV-999-DEDUP/tmp/work
cd $W/logs
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
nice -n 10 python3 arms.py > arms/run.txt 2>&1; echo "arms exit=$?"
cat arms/run.txt
flock $W/.rev.lock bash full-tests.sh rev999-fc41 rev
echo "S1-DONE $(date -u +%FT%TZ)"
