#!/bin/bash
## Usage: qubes-app-linux-usb-proxy.sh <checkout>
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/common.sh"
checkout="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
need_modules pytest jinja2

new_tests=(
   qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_017_ask_device_unchanged
   qubesusbproxy/tests.py::TC_30_USBProxy_core3::test_018_ask_device_replaced
)
status=0
cd "${checkout}" || exit 2
export PYTHONPATH="${core_path}:."
run_tests -v "${new_tests[@]}" || status=1
run_tests -q -rf qubesusbproxy/tests.py::TC_30_USBProxy_core3 || status=1
run_script "${here}/usb_export_cleanup.sh" "${checkout}" || status=1
exit "${status}"
