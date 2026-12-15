#!/bin/bash
# Runs inside the CI image as gitlab-runner. Arms for test_012 of
# QubesOS/qubes-core-admin-client#546: base code, revision, fix reverted, and
# the PR head's code, each as gitlab-runner (as CI runs) and as root.
set -u
BASE=$1 PRHEAD=$2 REV=$3
cp -a /mnt/src ~/src && cd ~/src || exit 1
git config --global --add safe.directory "$PWD"
pip3 install --quiet --group=dev --group=build . > /tmp/pip.log 2>&1 || { echo "pip install failed"; tail -5 /tmp/pip.log; exit 1; }
echo "### $(id -un) in $(. /etc/os-release; echo "$PRETTY_NAME"), python $(python3 -c 'import platform; print(platform.python_version())'), $(date -u +%FT%TZ)"
echo "### revision $(git log --oneline -1 "$REV")"
USERSITE=$(python3 -c 'import site; print(site.getusersitepackages())')
T=qubesadmin.tests.tools.qvm_template.TC_00_qvm_template.test_012_extract_rpm_symlink
run() {
    if [ "$1" = root ]; then
        echo "\$ sudo env PYTHONPATH=test-packages:$USERSITE python3 -m unittest -v $T   # as root"
        sudo env PYTHONPATH="test-packages:$USERSITE" python3 -m unittest -v "$T" 2>&1 | grep -v -E '^\s*$'
    else
        echo "\$ PYTHONPATH=test-packages python3 -m unittest -v $T   # as $1"
        PYTHONPATH=test-packages python3 -m unittest -v "$T" 2>&1 | grep -v -E '^\s*$'
    fi
}
arm() {
    echo
    echo "=== $1"
    run gitlab-runner
    run root
}
git checkout -q "$REV"
git checkout -q "$BASE" -- qubesadmin/tools/qvm_template.py
arm "base: qvm_template.py from main ${BASE:0:7}, test from the revision"
git checkout -q "$REV" -- qubesadmin/tools/qvm_template.py
arm "revision ${REV:0:7}"
git show "$REV" -- qubesadmin/tools/qvm_template.py | git apply -R
echo
echo "\$ git show ${REV:0:7} -- qubesadmin/tools/qvm_template.py | git apply -R"
git diff --stat
arm "revision with the fix reverted"
git checkout -q "$REV" -- qubesadmin/tools/qvm_template.py
git checkout -q "$PRHEAD" -- qubesadmin/tools/qvm_template.py
arm "qvm_template.py from the PR head ${PRHEAD:0:7}, test from the revision"
git checkout -q "$REV" -- qubesadmin/tools/qvm_template.py
git status --short --untracked-files=no
