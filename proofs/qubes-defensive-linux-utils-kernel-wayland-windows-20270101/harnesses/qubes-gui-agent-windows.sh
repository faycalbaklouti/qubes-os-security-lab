#!/bin/bash
# usage: qubes-gui-agent-windows.sh CLONE
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/lib.sh"

src="$1"
a="${here}/qubes-gui-agent-windows"
shim="${here}/win32-shim"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

python3 "${here}/extract_function.py" "${src}/gui-agent/capture.c" CaptureTeardown \
   > "${tmp}/capture_teardown.inc" || abort_setup "cannot extract CaptureTeardown"
compile_or_abort capture-teardown-check gcc -std=gnu11 -O0 -g -fsanitize=address,undefined \
   -fno-sanitize-recover=undefined -Wno-attributes -I"${shim}" -I"${src}/gui-agent" \
   -DCAPTURE_TEARDOWN_FUNCTION="\"${tmp}/capture_teardown.inc\"" \
   -o "${tmp}/capture-teardown-check" "${a}/capture-teardown-check.c"
run_case_program "${tmp}/capture-teardown-check"

finish
