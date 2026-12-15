#!/bin/bash
set -euo pipefail
cd /work
REPO=/repos/qubes-gui-agent-wayland
PROTO=/repos/qubes-gui-common/include

cat > config.h << 'CEOF'
#define _GNU_SOURCE 1
#define QUBES_HAS_SYSTEMD 1
CEOF

# Generate xdg-shell-protocol.h with wayland-scanner (same as meson.build)
XDG_XML=$(pkg-config --variable=pkgdatadir wayland-protocols)/stable/xdg-shell/xdg-shell.xml
wayland-scanner server-header "$XDG_XML" xdg-shell-protocol.h

PKGS="wayland-server wlroots xkbcommon pixman-1 libdrm xcb libsystemd"
gcc -g -O1 -Wall -Wextra -Wno-unused-parameter -Wno-calloc-transposed-args -Werror \
    -fsanitize=address,undefined -fno-sanitize-recover=all \
    -DWLR_USE_UNSTABLE \
    -DSIMULATE_STOCK_RUST_DROP \
    -I. -I"$REPO/cbits" -I"$PROTO" -I/repos/qubes-core-qubesdb/include \
    $(pkg-config --cflags $PKGS) \
    -o test_wayland_stock \
    test_wayland.c \
    "$REPO/cbits/qubes_data_source.c" \
    "$REPO/cbits/qubes_input.c" \
    $(pkg-config --libs $PKGS)

echo "=== [PRE-FIX STOCK] Finding 03 (zero-length MSG_CLIPBOARD_DATA paste crash) ==="
./test_wayland_stock f03_zero_clipboard || echo "stock f03_zero_clipboard FAILED as expected (rc=$?)"

echo "=== [PRE-FIX STOCK] Finding 03 (blocking client pipe deadlock) ==="
./test_wayland_stock f03_blocking_pipe_and_normal || echo "stock f03_blocking_pipe FAILED as expected (rc=$?)"

echo "=== [PRE-FIX STOCK] Finding 04 (MSG_WINDOW_DUMP_ACK drop & reconnect leak) ==="
ASAN_OPTIONS=detect_leaks=0 ./test_wayland_stock f04_dump_ack_and_reconnect || echo "stock f04_dump_ack FAILED as expected (rc=$?)"
