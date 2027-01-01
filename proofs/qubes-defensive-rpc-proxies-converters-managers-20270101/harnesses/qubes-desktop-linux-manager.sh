#!/bin/bash
## Usage: qubes-desktop-linux-manager.sh <checkout>
##
## Runs the tests of the tray widgets and of the updater under Xvfb.
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/common.sh"
checkout="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
need_modules pytest gi gbulb pytest_asyncio
command -v xvfb-run > /dev/null || { echo "setup: xvfb-run is missing" >&2; exit 2; }

new_tests=(
   qui/updater/tests/test_progress_page.py::test_read_stderrs_after_unusable_lines
   qui/updater/tests/test_progress_page.py::test_read_stdouts_after_non_utf8_line
   qui/tests/test_device_input_warning.py::test_attach_widgets_respect_denied_devices
   qui/tests/test_device_input_warning.py::test_denied_list_of_disposable_template_is_refreshed
)
status=0
RUN_PREFIX=(xvfb-run -a)
cd "${checkout}" || exit 2
export PYTHONPATH="${REPOS_DIR}/qubes-core-admin-client:${REPOS_DIR}/qubes-core-qrexec:."
run_tests -v "${new_tests[@]}" || status=1
run_tests -q -rf qui/tests qui/updater/tests || status=1
exit "${status}"
