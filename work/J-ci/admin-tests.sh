#!/bin/bash
# usage: admin-tests.sh <worktree> <test files...>; runs tests as a non-root container user (own inotify quota)
L=/srv/qubes-lab/runs/completion-20261212/J-ci
t=$1; shift
podman run --rm -v $L/wt/$t:/src:ro,Z -v $L/qrexec:/qrexec:ro,Z -v $L/stub:/stub:ro,Z localhost/perf2-pr1006-pylint:f43 bash -c "dnf install -q -y python3-pyasyncore python3-setuptools python3-lxml python3-docutils lvm2 vim-common util-linux shadow-utils >/dev/null 2>&1; pip3 install --quiet --root-user-action=ignore -r /src/ci/requirements.txt pytest setuptools 2>&1 | tail -3; useradd -m t; cp -a /src /tmp/s; cp -a /qrexec /tmp/q; chown -R t /tmp/s /tmp/q; cd /tmp/s && runuser -u t -- env PYTHONPATH=/stub:test-packages:/tmp/q python3 -m pytest -q -p no:cacheprovider $* 2>&1 | tail -15"
