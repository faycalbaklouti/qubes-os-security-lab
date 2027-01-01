#!/bin/bash
# Checks for qubes-app-linux-input-proxy. Argument: a clone of the repository.
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck source=lib.sh
. "${here}/lib.sh"

clone="$(cd -- "${1:?usage: $0 CLONE}" && pwd)"
scratch="$(mktemp -d)"
trap 'rm -rf -- "${scratch}"' EXIT
git -C "${clone}" archive HEAD | tar -x -m -C "${scratch}"

## The receiver is built the way the package builds it (src/Makefile, with
## -Werror). It exits before it opens /dev/uinput if stdin ends at once, so it
## runs here without privileges.
compile_or_abort "input-proxy-receiver" make -C "${scratch}/src" input-proxy-receiver
receiver="${scratch}/src/input-proxy-receiver"

rc=0
"${receiver}" -v </dev/null >/dev/null 2>&1 || rc=$?
case_result fix-receiver-short-verbose-option-takes-no-argument "${rc}"

rc=0
"${receiver}" --verbose </dev/null >/dev/null 2>&1 || rc=$?
case_result keep-receiver-long-verbose-option "${rc}"

rc=0
"${receiver}" -q -k </dev/null >/dev/null 2>&1 || rc=$?
case_result keep-receiver-quiet-keyboard-options "${rc}"

rc=0
"${receiver}" --no-such-option </dev/null >/dev/null 2>&1 || rc=$?
[ "${rc}" -eq 1 ] && rc=0 || rc=1
case_result keep-receiver-unknown-option-is-rejected "${rc}"

run_case_program python3 "${here}/qubes-app-linux-input-proxy/trigger_check.py" \
   "${scratch}/qubes-rpc/qubes-input-trigger"

finish
