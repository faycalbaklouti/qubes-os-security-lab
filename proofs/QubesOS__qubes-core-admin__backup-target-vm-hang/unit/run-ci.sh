#!/bin/sh
# usage: run-ci.sh <label> [pytest args...] ; uses the repo's own ./run-tests (pytest + coverage)
label=$1; shift
cd "$(dirname "$0")"
podman run --rm -v "$PWD:/w:Z" -w /w/qubes-core-admin qca-f41 \
  sh -c 'cat /proc/sys/kernel/random/boot_id; git log --oneline -1; git status --short; QUBES_TEST_SKIP_DEP=1 ./run-tests "$@"; echo "exit=$?"; rm -rf test-packages/qubes.egg-info .coverage*' sh "$@" \
  > "logs/$label.log" 2>&1
tail -15 "logs/$label.log"
