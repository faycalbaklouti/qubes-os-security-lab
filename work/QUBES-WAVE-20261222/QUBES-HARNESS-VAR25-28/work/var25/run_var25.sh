#!/usr/bin/env bash
set -euo pipefail

WORKDIR="<lanes>/QUBES-HARNESS-VAR25-28/work/var25"
TREES="<lanes>/qubeswave/trees"

build_and_run() {
    local rel="$1"
    local has_img="$2"
    local outdir="$WORKDIR/build-$rel"
    local log="$WORKDIR/var25-$rel.log"
    mkdir -p "$outdir/inc/qubes"

    local guid="$TREES/$rel/qubes-gui-daemon"
    local gcom="$TREES/$rel/qubes-gui-common"
    local vchan="$TREES/$rel/qubes-core-vchan-xen"
    local utils="$TREES/$rel/qubes-linux-utils"

    ln -sfn "$utils/qrexec-lib/pure.h" "$outdir/inc/qubes/pure.h"

    local pkgs="x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 libpng libnotify libconfig xenvchan"
    local pkg_cflags pkg_libs
    pkg_cflags="$(pkg-config --cflags $pkgs)"
    pkg_libs="$(pkg-config --libs $pkgs)"

    echo "=== Building VAR-25 harness for $rel (git $(git -C "$guid" rev-parse --short HEAD)) ===" | tee "$log"
    gcc -g -O1 -Wall -Wextra -fsanitize=address,undefined \
        -DHAS_CLIPBOARD_IMAGE="$has_img" \
        -DXSIDE_C_PATH="\"$guid/gui-daemon/xside.c\"" \
        -I"$outdir/inc" \
        -iquote "$guid/gui-daemon" \
        -I"$guid/include" \
        -I"$gcom/include" \
        -I"$vchan/vchan" \
        $pkg_cflags \
        "$WORKDIR/harness_var25.c" \
        "$guid/gui-daemon/png.c" \
        "$guid/gui-daemon/trayicon.c" \
        "$guid/gui-common/double-buffer.c" \
        "$guid/gui-common/error.c" \
        "$guid/common/list.c" \
        "$utils/qrexec-lib/qube-name.c" \
        "$utils/qrexec-lib/unicode.c" \
        "$utils/qrexec-lib/parse-integer.c" \
        -o "$outdir/harness_var25_$rel" \
        -lm $pkg_libs 2>&1 | tee -a "$log"

    echo "=== Running VAR-25 harness for $rel inside isolated unshare -Urm + 1MiB tmpfs on /var/run/qubes ===" | tee -a "$log"
    mkdir -p /var/run/qubes
    unshare -Urm sh -c "
        set -eu
        mount -t tmpfs -o size=1m tmpfs /var/run/qubes
        df -h /var/run/qubes
        ASAN_OPTIONS=detect_leaks=0 \"$outdir/harness_var25_$rel\"
    " 2>&1 | tee -a "$log"
}

build_and_run r44 1
build_and_run r43 0
