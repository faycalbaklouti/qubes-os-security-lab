#!/bin/bash
# usage: qubes-linux-utils.sh CLONE
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/lib.sh"

src="$1"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

compile_or_abort gpt-check gcc -std=gnu11 -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=undefined \
   -D_GNU_SOURCE -fno-strict-aliasing -fno-delete-null-pointer-checks -fno-strict-overflow \
   -DGPT_SOURCE="\"${src}/gptfixer/gpt.c\"" \
   -o "${tmp}/gpt-check" "${here}/qubes-linux-utils/gpt-check.c" -lz
run_case_program "${tmp}/gpt-check"

run_case_program bash "${here}/qubes-linux-utils/udev-dmroot-check.sh" "${src}/udev/qubes-dmroot-udev"
run_case_program bash "${here}/qubes-linux-utils/repo-gptfixer-test.sh" "${src}"

finish
