#!/bin/bash
set -euo pipefail
cd /srv/qubes-lab/exp-u10/work/f01-f02
PROTO=/srv/qubes-lab/exp-u10/repos/qubes-gui-common/include
VCHAN=/srv/qubes-lab/exp-u10/repos/qubes-core-vchan-xen/vchan
PURE=/srv/qubes-lab/exp-u10/repos/qubes-linux-utils/qrexec-lib
PKGS="x11 x11-xcb xcb xcb-shm xcb-aux glib-2.0 libpng libnotify libconfig"
WRAPS="-Wl,--wrap=openat -Wl,--wrap=ioctl -Wl,--wrap=xcb_shm_attach_fd_checked -Wl,--wrap=xcb_request_check -Wl,--wrap=xcb_shm_detach -Wl,--wrap=xcb_shm_put_image -Wl,--wrap=XCreatePixmap"

build_one() {
    local r="$1"
    local out="$2"
    gcc -g -O1 -Wall -Wextra -Wno-stringop-truncation -Werror \
        -fsanitize=address,undefined -fno-sanitize-recover=all \
        -I"$r" -I"$r/include" -I"$PROTO" -I"$VCHAN" -Iinc \
        $(pkg-config --cflags $PKGS) \
        -o "$out" \
        test_guid_harness.c \
        "$r/gui-daemon/trayicon.c" \
        "$r/gui-daemon/png.c" \
        "$r/common/list.c" \
        "$r/gui-common/double-buffer.c" \
        "$r/gui-common/error.c" \
        "$PURE/qube-name.c" \
        $WRAPS $(pkg-config --libs $PKGS) -lm
}

build_one /srv/qubes-lab/exp-u10/repos/qubes-gui-daemon test_guid_stock
build_one /srv/qubes-lab/exp-u10/work/f01-f02/repo-f01 test_guid_f01
build_one /srv/qubes-lab/exp-u10/work/f01-f02/repo-f02 test_guid_f02

Xvfb :95 -screen 0 1280x800x24 >/dev/null 2>&1 &
XPID=$!
trap "kill $XPID 2>/dev/null || true" EXIT
sleep 1
export DISPLAY=:95

echo "=== [PRE-FIX STOCK] Finding 01 ==="
./test_guid_stock f01_dup_amp
./test_guid_stock f01_victim_survives_enospc
./test_guid_stock f01_quota_and_regression

echo "=== [POST-FIX F01] Finding 01 ==="
./test_guid_f01 f01_dup_amp
./test_guid_f01 f01_victim_survives_enospc
./test_guid_f01 f01_quota_and_regression

echo "=== [PRE-FIX STOCK] Finding 02 ==="
./test_guid_stock f02_tray_pixmap

echo "=== [POST-FIX F02] Finding 02 ==="
./test_guid_f02 f02_tray_pixmap
