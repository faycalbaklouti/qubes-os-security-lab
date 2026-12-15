#!/bin/bash
L=/srv/qubes-lab/runs/completion-20261212/J-ci
for t in "$@"; do
  podman run --rm -v $L/wt/$t:/src:ro,Z -v $L/qrexec:/qrexec:ro,Z localhost/perf2-pr1006-pylint:f43 bash -c "cp -a /src /tmp/s && cd /tmp/s && pip3 install --quiet -r ci/requirements.txt >/dev/null 2>&1; echo \$(python3 -m pylint --version | head -1); PYTHONPATH=test-packages:/qrexec python3 -m pylint qubes > /tmp/out 2>&1; rc=\$?; grep -E \"^qubes/.*:[0-9]+:\" /tmp/out; grep rated /tmp/out; echo rc=\$rc" > $L/pylint-$t.log 2>&1
  echo "== $t tree=$(git -C $L/wt/$t rev-parse HEAD^{tree}) head=$(git -C $L/wt/$t rev-parse --short HEAD)"; cat $L/pylint-$t.log
done
