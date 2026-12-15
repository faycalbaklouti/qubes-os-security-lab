#!/bin/bash
# Unit reruns on the revised commit, chain 2 (container rev999-fc41-b): lint, coverage of the added lines,
# #1036 on top, and the release4.3 backports.
# usage: round2-s2.sh   (on the lane host; the lock keeps two ./run-tests out of the same tree, they share .coverage)
set -u
W=/srv/lanes/REV-999-DEDUP/tmp/work
cd $W/logs
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
bash lint.sh rev999-fc41-b rev; echo "lint exit=$?"; cat lint/lint-rev.txt
flock $W/.rev.lock bash patch-coverage.sh > patch-coverage.txt 2>&1; echo "coverage exit=$?"; cat patch-coverage.txt
bash stack-1036.sh > stack-1036.txt 2>&1; echo "stack exit=$?"; cat stack-1036.txt
bash release43.sh > release43.txt 2>&1; echo "release43 exit=$?"; cat release43.txt
echo "S2-DONE $(date -u +%FT%TZ)"
