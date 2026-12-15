#!/bin/bash
# CI's commands for this repository (.gitlab-ci.yml with the shared .lint job), run on the branch and,
# for mypy, on main too, in a Fedora 41 container.
set -u
dnf -q -y install git python3-black python3-pylint python3-mypy python3-pytest python3-coverage python3-setuptools python3-lxml python3-docutils python3-yaml python3-rpm python3-tqdm python3-pyxdg python3-daemon python3-systemd python3-dnf >/dev/null 2>&1
git config --global --add safe.directory '*'
cp -a /src /work && cd /work
git checkout -q fix/dracut-lvm-system-devices
echo "## branch commit $(git rev-parse HEAD) tree $(git rev-parse 'HEAD^{tree}') on main $(git rev-parse HEAD~1)"
echo "== files changed against main"; git diff --stat HEAD~1 HEAD
echo "== files changed under vmupdate/: $(git diff --name-only HEAD~1 HEAD -- vmupdate | wc -l)"
rpm -q black python3-pylint python3-mypy python3-pytest 2>&1 | grep -v 'not installed'
echo "== black -l80 --check"; black -l80 --check --extend-exclude artifacts/ vmupdate 2>&1 | tail -2
git clone -q --depth 1 https://github.com/QubesOS/qubes-core-admin-client /root/core-admin-client
echo "== pylint"; PYTHONPATH=/root/core-admin-client pylint-3 --ignore=artifacts vmupdate 2>&1 | tail -4
echo "== mypy on the branch"; mypy --install-types --non-interactive --ignore-missing-imports vmupdate 2>&1 | tail -3
echo "== ./run-tests.sh"; PYTHONPATH=/root/core-admin-client ./run-tests.sh 2>&1 | tail -4
git checkout -q HEAD~1
echo "== mypy on main $(git rev-parse --short HEAD)"; mypy --install-types --non-interactive --ignore-missing-imports vmupdate 2>&1 | tail -3
echo CI_CHECKS_DONE
