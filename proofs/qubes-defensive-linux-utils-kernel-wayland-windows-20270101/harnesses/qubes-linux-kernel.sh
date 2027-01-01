#!/bin/bash
# usage: qubes-linux-kernel.sh CLONE
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/lib.sh"

src="$1"
[ -f "${src}/kernel-updater.py" ] || abort_setup "no kernel-updater.py in ${src}"
python3 -c 'import packaging.version' || abort_setup "the python3 packaging module is missing"

run_case_program python3 "${here}/qubes-linux-kernel/kernel_updater_check.py" "${src}/kernel-updater.py"

finish
