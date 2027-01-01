#!/bin/bash
## Usage: REPOS_DIR=<clones> qubes-core-admin.sh <clone>
##
## Runs the unit tests of the touched modules (they must pass with and without
## the patches), then the checks of this folder (they fail without the patches).
set -o errexit
set -o nounset
set -o pipefail

: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
clone="$(cd -- "$1" && pwd)"
cd -- "${clone}"

export QUBES_TEST=1 CLONE="${clone}" REPOS_DIR
export PYTHONPATH="${clone}/test-packages:${REPOS_DIR}/qubes-core-qrexec"
python3 setup.py egg_info --egg-base test-packages > /dev/null

python3 -m pytest -q -p no:cacheprovider \
   qubes/tests/vm/mix/dvmtemplate.py qubes/tests/vm/dispvm.py \
   qubes/tests/vm/qubesvm.py qubes/tests/storage_lvm.py 2>&1 | tail -n 1
echo "repository unit tests: ok"

python3 -m pytest -q --tb=short -p no:cacheprovider "${here}/test_qubes_core_admin.py"
