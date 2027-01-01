#!/bin/bash
## Usage: qubes-core-vchan-xen.sh <clone of qubes-core-vchan-xen>
set -o errexit
set -o nounset
set -o pipefail

repo="$1"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

## Same Xen version switches as vchan/Makefile.linux
xen_version="$(pkg-config --modversion xencontrol)"
defines=()
if printf '%s\n' '4.18.0' "${xen_version}" | sort -CV; then
    defines+=(-DHAVE_XC_DOMAIN_GETINFO_SINGLE)
fi
if printf '%s\n' '4.22.0' "${xen_version}" | sort -CV; then
    defines+=(-DHAVE_RELEASE_DOMAIN_DOMID_WATCH)
fi

gcc -g -O1 -D_GNU_SOURCE "${defines[@]}" -Wall -Wextra -Werror \
    -fsanitize=address,undefined -fno-sanitize-recover=all \
    -DVCHAN_IO_SOURCE="\"${repo}/vchan/io.c\"" \
    -I"${repo}/vchan" "${here}/qubes-core-vchan-xen/peer_state.c" \
    -o "${tmp}/peer_state" || { echo "cannot build peer_state.c check" >&2; exit 2; }
ASAN_OPTIONS=detect_leaks=0 "${tmp}/peer_state"
