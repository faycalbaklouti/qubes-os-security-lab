#!/bin/bash
## Usage: qubes-app-linux-pdf-converter.sh <checkout>
##
## test_005_unreadable_directory_raises_badpath is left out: it relies on
## chmod 000 stopping the reader, which root ignores, so it fails for root on
## any commit.
set -o nounset
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/common.sh"
checkout="$(cd -- "${1:?usage: $0 <checkout>}" && pwd)"
need_modules pytest click tqdm

new_tests=(
   qubespdfconverter/tests/test_client.py::TC_ValidatePaths::test_006_same_output_name_raises_badpath
   qubespdfconverter/tests/test_client.py::TC_ValidatePaths::test_007_same_stem_in_other_directories_is_allowed
)
status=0
cd "${checkout}" || exit 2
export PYTHONPATH=.
run_tests -v "${new_tests[@]}" || status=1
run_tests -q -rf qubespdfconverter/tests \
   --deselect qubespdfconverter/tests/test_client.py::TC_ExpandDir::test_005_unreadable_directory_raises_badpath || status=1
exit "${status}"
