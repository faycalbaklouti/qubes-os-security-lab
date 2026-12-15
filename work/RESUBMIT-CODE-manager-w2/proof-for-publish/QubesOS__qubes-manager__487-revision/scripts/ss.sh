#!/bin/bash
# in-container: the checks:screenshots job of .gitlab-ci.yml on <ref>
set -u
REF=$1
rm -rf /tmp/qm && git clone -q /w/src/qubes-manager /tmp/qm && cd /tmp/qm && git checkout -q "$REF"
echo "=== qubes-manager $REF $(git log -1 --format='%h tree %t %s')"
echo "=== checks:screenshots: make ui; make res; PYTHONPATH=~/core-admin-client:~/manager:. xvfb-run python3 -m pytest -vv qubesmanager/tests/test_screenshots.py"
make ui >/dev/null 2>&1 && make res >/dev/null 2>&1 || { echo "make ui res failed"; exit 2; }
PYTHONPATH=/root/core-admin-client:/root/manager:. xvfb-run -a python3 -m pytest -p no:cacheprovider -vv qubesmanager/tests/test_screenshots.py > /tmp/ss.out 2>&1
rc=$?
grep -E "PASSED|FAILED|ERROR|SKIPPED| passed| failed| error" /tmp/ss.out | tail -15
echo "SCREENSHOTS_RC=$rc"
