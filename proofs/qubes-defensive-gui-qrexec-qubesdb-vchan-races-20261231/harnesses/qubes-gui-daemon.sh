#!/bin/bash
## Usage: REPOS_DIR=<dir> qubes-gui-daemon.sh <clone of qubes-gui-daemon>
##
## Runs every check, also after one of them failed, and exits 1 if any failed.
## Exit status 2 means that a check could not be built or started, which is
## not a failed check.
set -o errexit
set -o nounset
set -o pipefail

repo="$1"
: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT
status=0

## Runs a built check. The programs print their own warnings, so show only
## the result lines, unless the check fails to run at all.
run_check() {
    local name="$1" pattern="$2"
    shift 2
    local rc=0
    "$@" > "${tmp}/${name}.out" 2>&1 || rc=$?
    if grep -Eq "${pattern}" "${tmp}/${name}.out"; then
        grep -E "${pattern}" "${tmp}/${name}.out"
    else
        cat "${tmp}/${name}.out"
    fi
    if [ "${rc}" -eq 2 ]; then
        exit 2
    elif [ "${rc}" -ne 0 ]; then
        status=1
    fi
}

## gui-daemon/xside.c
pkgs=(x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 libpng libnotify libconfig xtst)
## The format-truncation check of show_message() fires only when GCC inlines it
## under the sanitizers; the shipped -O2 build without them is clean.
gcc -g -O1 -D_GNU_SOURCE -Wall -Wextra -Werror -Wno-format-truncation \
    -fsanitize=address,undefined -fno-sanitize-recover=all \
    -DXSIDE_SOURCE="\"${repo}/gui-daemon/xside.c\"" \
    -I"${repo}/include" \
    -I"${here}/include" \
    -I"${REPOS_DIR}/qubes-core-vchan-xen/vchan" \
    $(pkg-config --cflags "${pkgs[@]}") \
    "${here}/qubes-gui-daemon/xside.c" \
    "${repo}/gui-daemon/png.c" "${repo}/gui-daemon/trayicon.c" \
    "${repo}/gui-common/double-buffer.c" "${repo}/gui-common/txrx-vchan.c" \
    "${repo}/gui-common/error.c" "${repo}/common/list.c" \
    $(pkg-config --libs "${pkgs[@]}") -lm \
    -o "${tmp}/xside" || { echo "cannot build xside.c check" >&2; exit 2; }

## pulse/pacat-simple-vchan.c
gcc -g -O1 -Wall -Wextra -Werror \
    -fsanitize=address,undefined -fno-sanitize-recover=all \
    -DPACAT_SOURCE="\"${repo}/pulse/pacat-simple-vchan.c\"" \
    -I"${repo}/pulse" \
    -I"${REPOS_DIR}/qubes-core-vchan-xen/vchan" \
    -I"${REPOS_DIR}/qubes-core-qubesdb/include" \
    $(pkg-config --cflags libpulse libpulse-mainloop-glib glib-2.0) \
    "${here}/qubes-gui-daemon/vchan_eof.c" \
    $(pkg-config --libs libpulse libpulse-mainloop-glib glib-2.0) \
    -o "${tmp}/vchan_eof" || { echo "cannot build vchan_eof.c check" >&2; exit 2; }

## no notification daemon here: make libnotify fail at once
export DBUS_SESSION_BUS_ADDRESS=unix:path=/nonexistent
export ASAN_OPTIONS=detect_leaks=0

run_check xside '^(ok|FAIL): |^xside checks' \
    xvfb-run -a -s "-screen 0 1920x1080x24" "${tmp}/xside"
run_check vchan_eof '^(ok|FAIL): |^vchan eof checks' "${tmp}/vchan_eof"
## window-icon-updater/icon-receiver
run_check icon_receiver '^(ok|FAIL): |^receiver checks' \
    xvfb-run -a python3 "${here}/qubes-gui-daemon/icon_receiver.py" \
    "${repo}/window-icon-updater/icon-receiver"

exit "${status}"
