#!/bin/bash
set -u
W=/srv/qubes-lab/runs/CI-TRIAGE-20261214
OUT=$W/repro/core-admin-rtd; mkdir -p $OUT
d=$W/wt/rtd-r43-1018-deeff5d
cd $W/repos/qubes-core-admin && git worktree remove --force $d >/dev/null 2>&1; rm -rf $d; git worktree prune
git worktree add -q --detach $d origin/release4.3
cd $d && git -c user.name=ci-triage -c user.email=ci-triage@localhost merge -q --no-edit pr-1018 && git -c user.name=ci-triage -c user.email=ci-triage@localhost cherry-pick -x deeff5d90f >/dev/null && git log --format='  %h %s' -4
{ echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) image python:3.11-bookworm"; git -C $d log --format='tree: %H %s' -1; git -C $d log --format='  %h %s' -4
  podman run --rm -v $d:/src:ro,Z docker.io/library/python:3.11-bookworm bash -c '
    cp -a /src /work && cd /work
    apt-get update -qq >/dev/null 2>&1; apt-get install -y -qq graphviz >/dev/null 2>&1; echo "apt-exit=$?"
    pip install -q --root-user-action=ignore --upgrade pip setuptools sphinx 2>&1 | tail -1
    pip install -q --root-user-action=ignore -r ci/requirements.txt 2>&1 | tail -1
    make -C doc autoxml.rst >/dev/null 2>&1; echo "autoxml-exit=$?"
    cd doc && echo "$ python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . /tmp/html"
    python -m sphinx -T -W --keep-going -b html -d _build/doctrees -D language=en . /tmp/html 2>&1 | grep -E "WARNING|ERROR|build finished|build succeeded"; echo "SPHINX_EXIT=${PIPESTATUS[0]}"'; } > $OUT/rtd-release4.3+1018+deeff5d.log 2>&1
grep -E "WARNING|ERROR|build|SPHINX_EXIT" $OUT/rtd-release4.3+1018+deeff5d.log
echo RTD2-DONE
