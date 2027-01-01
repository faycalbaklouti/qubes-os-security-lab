#!/bin/bash
## Usage: qubes-app-linux-split-gpg2.sh <checkout>
##
## Runs the TC_Config tests, which build keyrings with the real gpg. The
## TC_Server tests start a gpg-agent behind the test server and are not run.
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/common.sh"
checkout="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
need_modules pytest
command -v gpg > /dev/null || { echo "setup: gpg is missing" >&2; exit 2; }

new_tests=(splitgpg2/test_server.py::TC_Config::test_014_keyring_refresh_is_locked)
status=0
cd "${checkout}" || exit 2
export PYTHONPATH=.
run_tests -v "${new_tests[@]}" || status=1
run_tests -q -rf splitgpg2/test_server.py -k TC_Config || status=1
exit "${status}"
