#!/bin/bash
# usage: admin-tests2.sh <worktree dir> <pytest args...>
# Like J-ci/admin-tests.sh, but installs the tree's entry points (pip install -e) so that
# storage pool and device-class entry points resolve and the preload tests can run.
J=/srv/qubes-lab/runs/completion-20261212/J-ci
t=$1; shift
podman run --rm -v "$t":/src:ro -v /srv/qubes-lab/repos/qubes-core-qrexec:/qrexec:ro -v $J/stub:/stub:ro,Z localhost/perf2-pr1006-pylint:f43 bash -c "
dnf install -q -y python3-pyasyncore python3-setuptools python3-lxml python3-docutils lvm2 vim-common util-linux shadow-utils >/dev/null 2>&1
pip3 install --quiet --root-user-action=ignore -r /src/ci/requirements.txt pytest setuptools 2>&1 | tail -3
useradd -m t; cp -a /src /tmp/s; mkdir /tmp/q; cp -a /qrexec/qrexec /tmp/q/; chown -R t /tmp/s /tmp/q
cd /tmp/s
pip3 install --quiet --root-user-action=ignore --no-deps --no-build-isolation -e . 2>&1 | tail -3
python3 --version
python3 -c 'import importlib.metadata as m; print(\"entry points: qubes.devices=%d qubes.storage=%d\" % (len(m.entry_points(group=\"qubes.devices\")), len(m.entry_points(group=\"qubes.storage\"))))'
runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q python3 -m pytest -q -p no:cacheprovider $* -W ignore 2>&1 | tail -\${TAILN:-25}"
