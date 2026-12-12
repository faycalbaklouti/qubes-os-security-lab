#!/bin/sh
# usage: client_tests.sh ; runs in container, writes /w/ci/out-v2/client-*.log
set -u
cd /w/qubes-core-admin-client
O=/w/ci/out-v2
export PATH="$HOME/.local/bin:$PATH"
T="qubesadmin.tests.backup.restore"
run() { # label ref-for-code
  rm -rf /tmp/c; git worktree add -f -q --detach /tmp/c fix-8481-v2
  (cd /tmp/c && git checkout -q $2 -- qubesadmin/backup/restore.py)
  (cd /tmp/c && echo "code: qubesadmin/backup/restore.py from $2; tests from fix-8481-v2 $(git rev-parse --short fix-8481-v2)" && PYTHONPATH=test-packages python3 -m unittest -v $T 2>&1) > $O/client-$1.log
  tail -3 $O/client-$1.log
  git worktree remove --force /tmp/c
}
git config --global --add safe.directory '*'
run prefix origin/main
run postfix fix-8481-v2
rm -rf /tmp/c; git worktree add -f -q --detach /tmp/c fix-8481-v2
cd /tmp/c
{ echo "== pylint qubesadmin/backup/restore.py qubesadmin/tests/backup/restore.py"
PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin/backup/restore.py qubesadmin/tests/backup/restore.py 2>&1 | tail -3
echo "== pylint qubesadmin (whole package)"
PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin 2>&1 | grep -E "rated|^qubesadmin/(backup|tests/backup)/restore"
echo "== mypy qubesadmin/backup/restore.py"
mypy --ignore-missing-imports --follow-imports=silent qubesadmin/backup/restore.py 2>&1 | tail -1
echo "== backupcompatibility (ENABLE_SLOW_TESTS=1)"
ENABLE_SLOW_TESTS=1 PYTHONPATH=test-packages python3 -m unittest qubesadmin.tests.backup.backupcompatibility 2>&1 | tail -3
} > $O/client-lint.log 2>&1
cat $O/client-lint.log
cd /; git -C /w/qubes-core-admin-client worktree remove --force /tmp/c
