#!/bin/bash
# Run pytest arguments in the qubes CI container on one worktree (egg-info for entry points, qrexec from the image).
# usage: ci.sh <worktree> <pytest args...>
set -u
WT=$1; shift
podman run --rm --network=none -v "$WT":/src:z -w /src localhost/qubes-ci-ca bash -c \
    'mkdir -p /tmp/egg && python3 setup.py -q egg_info --egg-base /tmp/egg >/dev/null 2>&1
     export PYTHONPATH=/tmp/egg:/src/test-packages:/opt/qubes-core-qrexec
     timeout 3600 python3 -m pytest -q -p no:cacheprovider -rfE "$@" 2>&1' bash "$@" | sed 's/\x1b\[[0-9;]*m//g'
