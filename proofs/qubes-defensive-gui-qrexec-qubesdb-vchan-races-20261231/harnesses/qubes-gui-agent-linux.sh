#!/bin/bash
## Usage: REPOS_DIR=<dir> qubes-gui-agent-linux.sh <clone of qubes-gui-agent-linux>
set -o errexit
set -o nounset
set -o pipefail

repo="$1"
: "${REPOS_DIR:?set REPOS_DIR to the directory that holds the repository clones}"
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

pkgs=(x11 xdamage xcomposite xcursor xfixes libpng dbus-1)
agent="${repo}/gui-agent"
gcc -g -O1 -D_GNU_SOURCE -Wall -Wextra -Werror \
    -fsanitize=address,undefined -fno-sanitize-recover=all \
    -DVMSIDE_SOURCE="\"${agent}/vmside.c\"" \
    -I"${repo}/include" \
    -I"${here}/include" \
    -I"${REPOS_DIR}/qubes-core-vchan-xen/vchan" \
    -I"${REPOS_DIR}/qubes-core-qubesdb/include" \
    $(pkg-config --cflags "${pkgs[@]}") \
    "${here}/qubes-gui-agent-linux/wmname.c" \
    "${agent}/clipboard-png.c" "${agent}/encoding.c" "${agent}/error.c" \
    "${agent}/list.c" "${agent}/txrx-vchan.c" \
    "${here}/qubes-gui-agent-linux/stubs.c" \
    $(pkg-config --libs "${pkgs[@]}") -lXext -lunistring \
    -o "${tmp}/wmname" || { echo "cannot build wmname.c check" >&2; exit 2; }
ASAN_OPTIONS=detect_leaks=0 xvfb-run -a "${tmp}/wmname"
