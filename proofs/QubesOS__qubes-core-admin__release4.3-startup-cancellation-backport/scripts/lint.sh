set -u
cd /work/core-admin
git config --global --add safe.directory '*'
files="qubes/api/__init__.py qubes/utils.py qubes/vm/qubesvm.py qubes/vm/__init__.py qubes/tests/init.py qubes/tests/integ/basic.py qubes/tests/integ/dispvm.py"
rm -rf /work/lint; mkdir -p /work/lint
for ref in origin/release4.3 ${1:-HEAD}; do
  tag=$(echo $ref | tr '/' '_')
  rm -rf /tmp/wt; git worktree prune; git worktree add -q --detach /tmp/wt $ref
  cd /tmp/wt
  black -l80 --check $files > /work/lint/$tag.black 2>&1; echo "black rc=$?" >> /work/lint/$tag.black
  PYTHONPATH=test-packages:/work/qubes-core-qrexec timeout 1500 python3 -m pylint --rcfile=.pylintrc $files > /work/lint/$tag.pylint 2>&1; echo "pylint rc=$?" >> /work/lint/$tag.pylint
  timeout 1500 mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /work/lint/$tag.mypy 2>&1; echo "mypy rc=$?" >> /work/lint/$tag.mypy
  cd /work/core-admin; git worktree remove --force /tmp/wt; git worktree prune
done
