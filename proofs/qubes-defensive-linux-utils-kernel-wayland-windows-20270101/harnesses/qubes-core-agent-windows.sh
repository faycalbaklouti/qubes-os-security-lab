#!/bin/bash
# usage: qubes-core-agent-windows.sh CLONE
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/lib.sh"

src="$1"
c="${here}/qubes-core-agent-windows"
shim="${here}/win32-shim"
rpc="${src}/src/qubes-rpc-services"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

cflags=(-std=gnu11 -O0 -g "-fsanitize=address,undefined" -fno-sanitize-recover=undefined
        -Wno-attributes -I"${shim}")

compile_or_abort filecopy-error-check gcc "${cflags[@]}" -I"${rpc}/common" \
   -DFILECOPY_ERROR_SOURCE="\"${rpc}/common/filecopy-error.c\"" \
   -o "${tmp}/filecopy-error-check" "${c}/filecopy-error-check.c"
run_case_program "${tmp}/filecopy-error-check"

compile_or_abort clipboard-copy-check gcc "${cflags[@]}" \
   -DCLIPBOARD_COPY_SOURCE="\"${rpc}/clipboard-copy/clipboard-copy.c\"" \
   -o "${tmp}/clipboard-copy-check" "${c}/clipboard-copy-check.c"
run_case_program "${tmp}/clipboard-copy-check"

finish
