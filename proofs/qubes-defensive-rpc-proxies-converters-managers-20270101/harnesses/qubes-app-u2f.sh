#!/bin/bash
## Usage: qubes-app-u2f.sh <checkout>
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/common.sh"
checkout="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
need_modules pytest pytest_asyncio fido2

new_tests=(
   qubesctap/tests/test_uhid.py::test_report_reply_uses_id_of_kernel_event
   qubesctap/tests/test_qctap_proxy.py::test_hid_serial_is_bytes
)
status=0
cd "${checkout}" || exit 2
export PYTHONPATH=.
run_tests -v "${new_tests[@]}" || status=1
run_tests -q -rf qubesctap/tests || status=1
exit "${status}"
