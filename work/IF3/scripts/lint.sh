#!/bin/bash
# in-container lint: pylint on changed modules (main vs fix branch) and black on black-formatted files
set -u
rm -rf /tmp/qm && git clone -q /w/qubes-manager /tmp/qm && cd /tmp/qm
export PYTHONPATH=/root/core-admin-client:/tmp/qm
for ref in origin/main fix/10996-clear-threads fix/10433-name-dot; do
  git checkout -q $ref; make ui res >/dev/null 2>&1
  echo "===== $ref $(git log -1 --format=%h)"
  python3 -m pylint --version | head -1
  python3 -m pylint qubesmanager/qube_manager.py qubesmanager/settings.py qubesmanager/clone_vm.py 2>&1 | tail -4
  python3 -m black --version | head -1
  python3 -m black -l88 --check qubesmanager/settings.py qubesmanager/tests/test_vm_settings.py 2>&1 | tail -2
done
