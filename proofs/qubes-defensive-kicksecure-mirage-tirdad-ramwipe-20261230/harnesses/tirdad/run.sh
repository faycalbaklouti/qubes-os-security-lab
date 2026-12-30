#!/bin/bash
## Usage: run.sh REPO_CHECKOUT
## Reads the build command of the real debian/tirdad-dkms.dkms, replaces
## $kernelver like dkms does for a kernel that is not running, and lets the real
## top level Makefile print what it would do (make -n). Nothing is built.
## Exit status 0 when every check passes.
REPO="$(cd "$1" && pwd)"
WORK="$(mktemp -d "${TMPDIR:-/tmp}/tdXXXXXXXX")"
trap 'rm -rf "${WORK}"' EXIT
failed=0
check() { if [ "$2" -eq 0 ]; then echo "ok: $1"; else echo "FAIL: $1"; failed=1; fi; }

target_kernel="6.99.0-target"
running_kernel="$(uname -r)"
[ "${target_kernel}" != "${running_kernel}" ] || { echo "pick another target kernel"; exit 2; }

kernelver="${target_kernel}"
declare -a MAKE
## the dkms.conf is shell code
# shellcheck disable=SC1090
source "${REPO}/debian/tirdad-dkms.dkms"
## dkms replaces $kernelver in the command before it runs it
make_command="${MAKE[0]//\$kernelver/${target_kernel}}"
echo "dkms runs: ${make_command}"

cp -r "${REPO}/Makefile" "${REPO}/module" "${WORK}/"
## -n prints the commands and runs none of them
output="$(cd "${WORK}" && eval "${make_command/make /make -n }" 2>&1)"
echo "${output}" | sed "s#${WORK}#<scratch>#g" | sed 's/^/    /'
case "${output}" in *"/lib/modules/${target_kernel}/build"*) rc=0 ;; *) rc=1 ;; esac
check "the kernel headers of the target kernel are used (running kernel is ${running_kernel})" "${rc}"

if [ "${failed}" -eq 0 ]; then echo "all checks passed"; else echo "some checks failed"; fi
exit "${failed}"
