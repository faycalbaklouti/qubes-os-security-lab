#!/bin/bash
set -u
W=/srv/lanes/REBASE-1006/work
podman exec rb1006-fc44 bash -c 'rpm -q python3-sphinx >/dev/null 2>&1 || dnf -y -q install python3-sphinx >/dev/null 2>&1; rpm -q python3-sphinx python3-pylint'
for arm in main c2; do
  podman exec -w /w/wt/$arm -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc44 python3 -m pylint qubes > $W/pylint-ci-$arm.txt 2>&1
  echo "pylint $arm $(git -C $W/wt/$arm rev-parse --short HEAD): exit=$? $(grep -c -E ': [A-Z][0-9]{4}' $W/pylint-ci-$arm.txt) messages; $(grep 'rated' $W/pylint-ci-$arm.txt)"
done
echo PYLINT-CI-DONE
