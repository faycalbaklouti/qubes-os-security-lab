#!/bin/bash
# usage: qubes-gui-agent-wayland.sh CLONE
here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
source "${here}/lib.sh"

src="$1"
w="${here}/qubes-gui-agent-wayland"
tmp="$(mktemp -d)"
trap 'rm -rf -- "${tmp}"' EXIT

pkg-config --exists wayland-server || abort_setup "libwayland-server development files are missing"
read -ra wayland_cflags <<< "$(pkg-config --cflags wayland-server)"
read -ra wayland_libs <<< "$(pkg-config --libs wayland-server)"
cflags=(-std=gnu11 -O0 -g "-fsanitize=address,undefined" -fno-sanitize-recover=undefined
        "${wayland_cflags[@]}")

# qubes_data_source.c is compiled as it is. main.h, which pulls in most of
# wlroots, is replaced by a copy in the build directory, found before the real one.
mkdir "${tmp}/cbits"
cp -- "${src}/cbits/qubes_data_source.c" "${src}/cbits/qubes_data_source.h" "${src}/cbits/common.h" "${tmp}/cbits/"
cp -- "${w}/shim/main.h" "${tmp}/cbits/main.h"
compile_or_abort data-source-check gcc "${cflags[@]}" -I"${tmp}/cbits" -I"${w}/shim" \
   -o "${tmp}/data-source-check" "${w}/data-source-check.c" "${wayland_libs[@]}"
run_case_program "${tmp}/data-source-check"

python3 "${here}/extract_function.py" "${src}/cbits/qubes_xwayland.c" qubes_xwayland_surface_set_parent \
   > "${tmp}/set_parent.inc" || abort_setup "cannot extract qubes_xwayland_surface_set_parent"
compile_or_abort xwayland-parent-check gcc "${cflags[@]}" -I"${src}/cbits" -I"${w}/shim" \
   -DXWAYLAND_FUNCTION="\"${tmp}/set_parent.inc\"" \
   -o "${tmp}/xwayland-parent-check" "${w}/xwayland-parent-check.c" "${wayland_libs[@]}"
run_case_program "${tmp}/xwayland-parent-check"

finish
