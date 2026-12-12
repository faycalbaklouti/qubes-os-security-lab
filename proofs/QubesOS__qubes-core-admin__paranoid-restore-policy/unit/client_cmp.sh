#!/bin/sh
cd /w/qubes-core-admin-client; git config --global --add safe.directory '*'
O=/w/ci/out-v2
for ref in origin/main fix-8481-v2; do
  l=$(echo $ref | tr / -)
  rm -rf /tmp/c; git worktree add -f -q --detach /tmp/c $ref
  cd /tmp/c
  ENABLE_SLOW_TESTS=1 PYTHONPATH=test-packages python3 -m unittest -v qubesadmin.tests.backup.backupcompatibility > $O/client-compat-$l.log 2>&1
  mypy --ignore-missing-imports --follow-imports=silent qubesadmin/backup/restore.py > $O/client-mypy-$l.log 2>&1
  PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin > $O/client-pylint-all-$l.log 2>&1
  cd /w/qubes-core-admin-client; git worktree remove --force /tmp/c
  echo "$ref: compat $(tail -1 $O/client-compat-$l.log) | mypy $(tail -1 $O/client-mypy-$l.log) | pylint $(grep rated $O/client-pylint-all-$l.log)"
done
diff <(grep -v rated $O/client-pylint-all-origin-main.log | sed 's/:[0-9]*:[0-9]*:/:/' | sort) <(grep -v rated $O/client-pylint-all-fix-8481-v2.log | sed 's/:[0-9]*:[0-9]*:/:/' | sort) && echo "pylint messages: identical"
diff <(sed 's/:[0-9]*:/:/' $O/client-mypy-origin-main.log) <(sed 's/:[0-9]*:/:/' $O/client-mypy-fix-8481-v2.log) && echo "mypy messages: identical"
grep -E "^(ERROR|FAIL):" $O/client-compat-*.log
