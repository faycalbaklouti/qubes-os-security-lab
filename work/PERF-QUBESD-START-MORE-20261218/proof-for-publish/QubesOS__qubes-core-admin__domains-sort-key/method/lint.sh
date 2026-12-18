#!/bin/bash
# CI's lint jobs (black -l80 on qubes/, pylint qubes, mypy) in the CI container on one worktree.
# usage: lint.sh <worktree> <name>
set -u
WT=$1; NAME=$2
podman run --rm --network=none -v "$WT":/src:z -w /src localhost/qubes-ci-ca bash -c '
    export PYTHONPATH=/src/test-packages:/opt/qubes-core-qrexec
    black -l80 --check --diff --extend-exclude artifacts/ qubes > /tmp/black.log 2>&1; e=$?
    tail -2 /tmp/black.log; echo "black exit=$e"
    python3 -m pylint qubes > /tmp/pylint.log 2>&1; e=$?
    grep -E "^qubes/|rated" /tmp/pylint.log | tail -25; echo "pylint exit=$e"
    mypy --install-types --non-interactive --ignore-missing-imports --exclude tests/ qubes > /tmp/mypy.log 2>&1; e=$?
    tail -5 /tmp/mypy.log; echo "mypy exit=$e"' > "/srv/lanes/PERF-QUBESD-START-MORE-20261218/out/logs/lint-$NAME.log" 2>&1
echo "LINT_DONE $NAME"
