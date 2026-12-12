#!/bin/sh
cd "$(dirname "$0")"
R=qubes-core-admin
set -x
git -C $R checkout -q fix-9739
git -C $R checkout origin/main -- qubes/backup.py
./run-unit.sh p3-main-prefix-new qubes.tests.backup -k test_030 -k TC_30
git -C $R checkout fix-9739 -- qubes/backup.py
./run-unit.sh p3-main-postfix-new qubes.tests.backup -k test_030 -k TC_30
git -C $R status --short
git -C $R checkout -q v4353-fix9739
cp scratch_9739.py $R/qubes/tests/scratch_9739.py
git -C $R show r43-check:qubes/tests/backup.py > $R/qubes/tests/backup.py
git -C $R checkout v4.3.53 -- qubes/backup.py
./run-unit.sh p3-v4353-prefix qubes.tests.scratch_9739 qubes.tests.backup.TC_30_BackupTargetVM
git -C $R checkout v4353-fix9739 -- qubes/backup.py
./run-unit.sh p3-v4353-postfix qubes.tests.scratch_9739 qubes.tests.backup.TC_30_BackupTargetVM
rm -f $R/qubes/tests/scratch_9739.py $R/qubes/tests/backup.py
git -C $R status --short
git -C $R checkout -q fix-9739
