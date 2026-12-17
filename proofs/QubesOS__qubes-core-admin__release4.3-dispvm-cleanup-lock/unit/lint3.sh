
set -u
cd /work/core-admin
git config --global --add safe.directory '*'
rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt release4.3-dispvm-cleanup-lock
cd /tmp/wt
rm -rf /work/lint3; mkdir -p /work/lint3
black -l80 --check qubes/vm/dispvm.py qubes/tests/vm/dispvm.py > /work/lint3/black 2>&1; echo "black rc=$?" >> /work/lint3/black
PYTHONPATH=test-packages:/work/qubes-core-qrexec timeout 1500 python3 -m pylint --rcfile=.pylintrc qubes/vm/dispvm.py qubes/tests/vm/dispvm.py > /work/lint3/pylint 2>&1; echo "pylint rc=$?" >> /work/lint3/pylint
timeout 1500 mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /work/lint3/mypy 2>&1; echo "mypy rc=$?" >> /work/lint3/mypy
cd /work/core-admin; git worktree remove --force /tmp/wt; git worktree prune
