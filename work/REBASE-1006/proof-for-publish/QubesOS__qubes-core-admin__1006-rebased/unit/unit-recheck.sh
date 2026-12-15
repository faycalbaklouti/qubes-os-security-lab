#!/bin/bash
# Recheck of the qmemman test arms and CI lint on the final head, same containers as the earlier runs.
set -u
W=/srv/lanes/REBASE-1006/work
date -u
for arm in c1 v2 v2-tests-on-main v2-tests-on-rb1006 v2-no-claim-flag; do
  echo "===== arm $arm: $(git -C $W/wt/$arm rev-parse --short HEAD) $(git -C $W/wt/$arm status --short | tr '\n' ' ')"
  podman exec -w /w/wt/$arm -e QUBES_TEST=1 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc41 \
    python3 -m pytest -q -p no:cacheprovider -rf qubes/tests/qmemman.py 2>&1 | grep -E 'passed|failed|^FAILED' | tail -4
done
echo "===== pylint (CI command) on v2"; podman exec -w /w/wt/v2 -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc44 python3 -m pylint qubes > $W/pylint-ci-v2-recheck.txt 2>&1; echo "exit=$? $(grep -c -E ': [A-Z][0-9]{4}' $W/pylint-ci-v2-recheck.txt) messages; $(grep rated $W/pylint-ci-v2-recheck.txt)"
echo "===== black on v2"; podman exec -w /w/wt/v2 rb1006-fc44 black -l80 --check --extend-exclude artifacts/ qubes 2>&1 | tail -1
echo "===== versions"; podman exec rb1006-fc44 sh -c 'python3 -m pylint --version | head -1; black --version | head -1; mypy --version'
echo RECHECK-DONE
