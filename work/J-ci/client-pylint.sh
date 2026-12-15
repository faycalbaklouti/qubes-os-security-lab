#!/bin/bash
# Run core-admin-client CI pylint command in qubesos-ci image on several trees
set -u
L=/srv/qubes-lab/runs/completion-20261212/J-ci
cd $L/qubes-core-admin-client
G="git -c user.name=t -c user.email=t@t -c commit.gpgsign=false"
mk() { name=$1; shift; rm -rf $L/wt/$name; git worktree add -q --detach $L/wt/$name "$1"; shift; for m in "$@"; do (cd $L/wt/$name && $G merge -q --no-edit "$m") || echo MERGEFAIL $name $m; done; }
mkdir -p $L/wt
mk c-main origin/main
mk c-542 pr542
mk c-543 pr543
mk c-544 pr544
mk c-545 pr545
mk c-543+542 pr543 pr542
mk c-544+542 pr544 pr542
mk c-545+542 pr545 pr542
for t in c-main c-542 c-543 c-544 c-545 c-543+542 c-544+542 c-545+542; do
  podman run --rm -v $L/wt/$t:/src:Z -w /tmp registry.gitlab.com/qubesos/docker-images/qubesos-ci:latest bash -c "cp -a /src /tmp/s && cd /tmp/s && (sudo dnf install -q -y python3-rpm python3-xlib >/dev/null 2>&1 || dnf install -q -y python3-rpm python3-xlib >/dev/null 2>&1); pip3 install --quiet --group=dev . >/dev/null 2>&1; export PATH=\$HOME/.local/bin:\$PATH; echo pylint \$(python3 -m pylint --version | head -1); PYTHONPATH=test-packages python3 -m pylint --extension-pkg-whitelist=rpm,lxml qubesadmin > /tmp/out 2>&1; rc=\$?; grep -E \"^qubesadmin/.*:[0-9]+:\" /tmp/out; grep rated /tmp/out; echo rc=\$rc" > $L/pylint-$t.log 2>&1
  echo "== $t $(git -C $L/wt/$t rev-parse HEAD^{tree})"; cat $L/pylint-$t.log
done
