#!/bin/bash
## Usage: qubes-manager.sh <checkout>
##
## Builds the forms and resources that the tests import (they are generated
## files that the repository does not track), then runs the tests under Xvfb.
## RCC names the Qt resource compiler; the default is the one the Makefile uses.
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/common.sh"
checkout="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
need_modules pytest PyQt6.QtWidgets pytestqt qasync
PATH="$(dirname -- "$(command -v "${PYTHON}")"):${PATH}"
for tool in xvfb-run pyuic6 make; do
   command -v "${tool}" > /dev/null || { echo "setup: ${tool} is missing" >&2; exit 2; }
done

cd "${checkout}" || exit 2
make_args=()
[ -z "${RCC:-}" ] || make_args+=("RCC=${RCC}")
make ui res "${make_args[@]}" > /dev/null || { echo "setup: make ui res failed" >&2; exit 2; }
[ -s qubesmanager/resources.py ] || { echo "setup: no resources.py, set RCC" >&2; exit 2; }

new_tests=(
   qubesmanager/tests/test_backup.py::test_25_cancel_in_progress_ignores_thread_result
   qubesmanager/tests/test_backup.py::test_26_cancel_of_finished_backup_does_not_poweroff
)
status=0
RUN_PREFIX=(xvfb-run -a)
export PYTHONPATH="${REPOS_DIR}/qubes-core-admin-client:${REPOS_DIR}/qubes-linux-utils/imgconverter:."
run_tests -v "${new_tests[@]}" || status=1
run_tests -q -rf qubesmanager/tests || status=1
exit "${status}"
