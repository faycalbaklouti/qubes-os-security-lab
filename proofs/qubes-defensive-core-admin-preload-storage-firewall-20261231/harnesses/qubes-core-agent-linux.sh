#!/bin/bash
## Usage: REPOS_DIR=<clones> qubes-core-agent-linux.sh <clone>
##
## Runs the unit tests of the firewall module (they must pass with and without
## the patches), then the checks of this folder (they fail without the patches).
set -o errexit
set -o nounset
set -o pipefail

: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
clone="$(cd -- "$1" && pwd)"
cd -- "${clone}"

export CLONE="${clone}" REPOS_DIR
export PYTHONPATH="${REPOS_DIR}/qubes-core-admin/test-packages"

python3 -m unittest qubesagent.test_firewall 2>&1 | tail -n 3 | tr '\n' ' '
echo
echo "repository unit tests: ok"

python3 -m pytest -q --tb=short -p no:cacheprovider "${here}/test_qubes_core_agent_linux.py"
