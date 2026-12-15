#!/bin/bash
# EXP-U27-ver: rebuild finding 01 in its final form on a build host and run every check (logs in build/logs)
set -u
W=/srv/qubes-lab/runs/EXP-U27-ver
mkdir -p $W/build/logs $W/scripts
cd $W
bash $W/build-f1.sh > $W/build/logs/build.log 2>&1; echo "build rc=$?"
cp $W/real-save-check.py $W/build/real-save-check.py
bash $W/scripts/run-real-check.sh > $W/build/logs/real-save-check.log 2>&1
bash $W/scripts/cmp-rpm.sh > $W/build/logs/cmp-rpm.txt 2>&1
bash $W/scripts/backport-check.sh > $W/build/logs/backport-check.log 2>&1
grep -E "^== unit arm|^Ran |^OK|^FAILED|fix commit|cherry-pick|IDENTICAL_HUNK|rpmbuild rc|^[0-9a-f]{64} " $W/build/logs/build.log | cut -c1-170
grep -E "REAL_OBJECT_CHECK_OK|^== " $W/build/logs/real-save-check.log
grep -E "differ$|IDENTICAL|files:|pyc files" $W/build/logs/cmp-rpm.txt | cut -c1-200
cat $W/build/logs/backport-check.log | tail -n 5 | cut -c1-160
git -C $W/build/src show f1-main --format='%H %an <%ae>%n%s' -- qubes/api/internal.py | head -30
