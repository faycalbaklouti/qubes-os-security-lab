#!/bin/bash
set -u
W=/srv/lanes/REBASE-1006/work
podman exec rb1006-fc44 bash -c 'rpm -q python3-mypy >/dev/null 2>&1 || dnf -y -q install python3-mypy python3-types-docutils python3-types-pyyaml >/dev/null 2>&1; python3 -m pip install -q lxml-stubs 2>&1 | tail -1; [ -d /w/qubes-core-qrexec ] || git clone -q https://github.com/QubesOS/qubes-core-qrexec /w/qubes-core-qrexec'
for arm in main c2; do
  echo "===== $arm $(git -C $W/wt/$arm rev-parse --short HEAD)"
  echo "--- black $(podman exec rb1006-fc44 black --version | head -1): black -l80 --check --diff --extend-exclude artifacts/ qubes"
  podman exec -w /w/wt/$arm rb1006-fc44 black -l80 --check --diff --extend-exclude artifacts/ qubes 2>&1 | tail -5
  echo "--- pylint $(podman exec rb1006-fc44 python3 -m pylint --version | head -1): PYTHONPATH=test-packages:qubes-core-qrexec python3 -m pylint qubes"
  podman exec -w /w/wt/$arm -e PYTHONPATH=test-packages:/w/qubes-core-qrexec rb1006-fc44 python3 -m pylint qubes > $W/pylint-$arm.txt 2>&1
  echo "pylint exit=$?"; grep -E '^\*\*\*|^[a-z].*: [A-Z][0-9]{4}' $W/pylint-$arm.txt | sed -e 's/:[0-9]*:[0-9]*:/:/' | sort > $W/pylint-$arm.msgs
  wc -l < $W/pylint-$arm.msgs; tail -3 $W/pylint-$arm.txt
  echo "--- mypy $(podman exec rb1006-fc44 mypy --version): mypy --ignore-missing-imports --exclude tests/ qubes"
  podman exec -w /w/wt/$arm rb1006-fc44 mypy --ignore-missing-imports --exclude tests/ qubes > $W/mypy-$arm.txt 2>&1
  echo "mypy exit=$?"; tail -2 $W/mypy-$arm.txt
done
echo "===== pylint messages only on the branch:"; comm -13 $W/pylint-main.msgs $W/pylint-c2.msgs
echo "===== mypy errors only on the branch:"; diff <(sed -e 's/:[0-9]*:/:/' $W/mypy-main.txt | grep error | sort) <(sed -e 's/:[0-9]*:/:/' $W/mypy-c2.txt | grep error | sort) | grep '^>' || echo none
