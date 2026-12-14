#!/bin/bash
set -u
cd src/qubes-core-admin
H=$(git rev-parse HEAD); B=$(git rev-parse origin/main)
for arm in before after revert; do
  rm -rf wt-$arm; git worktree prune
  git worktree add -q --detach wt-$arm $H
  case $arm in
    before) git -C wt-$arm checkout -q $B -- qubes/backup.py ;;
    revert) git -C wt-$arm show $H -- qubes/backup.py | git -C wt-$arm apply -R ;;
  esac
  echo "######## ARM $arm: tests from $H, qubes/backup.py sha256 $(sha256sum wt-$arm/qubes/backup.py | cut -c1-16)"
  git -C wt-$arm diff --stat $H
  ci-run.sh wt-$arm unit-$arm 2>&1 | sed -n '/== pytest/,$p'
  podman run --rm --network=none -v wt-$arm:/src:ro,Z -w /src -e PYTHONDONTWRITEBYTECODE=1 localhost/r8867-ci:latest bash -c '
    cp -a /src /tmp/src && cd /tmp/src && python3 setup.py -q egg_info --egg-base test-packages >/dev/null 2>&1; export QUBES_TEST=1
    PYTHONPATH=test-packages:/qubes-core-qrexec python3 -m pytest -p no:cacheprovider -q -W ignore::DeprecationWarning qubes/tests/api_admin.py -k test_613 2>&1 | grep -E "^E |Error|assert|passed|failed" | head -12'
done
for arm in before after revert; do git worktree remove --force wt-$arm; done
