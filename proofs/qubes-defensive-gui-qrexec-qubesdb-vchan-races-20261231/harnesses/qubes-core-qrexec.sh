#!/bin/bash
## Usage: REPOS_DIR=<dir> qubes-core-qrexec.sh <clone of qubes-core-qrexec>
set -o errexit
set -o nounset
set -o pipefail

repo="$1"
: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

gcc -g -O1 -std=gnu11 -D_POSIX_C_SOURCE=200809L -D_GNU_SOURCE \
    -Wall -Wextra -Werror \
    -fsanitize=address,undefined -fno-sanitize-recover=all \
    -DQD_SOURCE="\"${repo}/daemon/qrexec-daemon.c\"" \
    -I"${repo}/libqrexec" -I"${REPOS_DIR}/qubes-core-vchan-xen/vchan" \
    "${here}/qubes-core-qrexec/service_connect.c" \
    "${repo}/daemon/qrexec-daemon-common.c" \
    "${repo}/libqrexec/buffer.c" "${repo}/libqrexec/exec.c" "${repo}/libqrexec/ioall.c" "${repo}/libqrexec/log.c" "${repo}/libqrexec/open_logger.c" "${repo}/libqrexec/process_io.c" "${repo}/libqrexec/remote.c" "${repo}/libqrexec/replace.c" "${repo}/libqrexec/toml.c" "${repo}/libqrexec/txrx-vchan.c" "${repo}/libqrexec/unix-server.c" "${repo}/libqrexec/vchan_timeout.c" "${repo}/libqrexec/write-stdin.c" \
    -o "${tmp}/service_connect" || { echo "cannot build service_connect.c check" >&2; exit 2; }
## The daemon logs the calls that it refuses. Show that only when the test
## itself fails to run, for example on a sanitizer report.
status=0
ASAN_OPTIONS=detect_leaks=0 "${tmp}/service_connect" > "${tmp}/output" 2>&1 || status=$?
if grep -Eq '^qrexec-daemon checks' "${tmp}/output"; then
    grep -E '^(ok|FAIL): |^qrexec-daemon checks' "${tmp}/output"
else
    cat "${tmp}/output"
fi
exit "${status}"
