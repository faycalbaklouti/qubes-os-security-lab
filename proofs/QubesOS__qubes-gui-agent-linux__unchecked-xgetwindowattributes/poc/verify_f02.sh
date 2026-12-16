#!/bin/bash
# Deterministic pre-fix vs post-fix verification for gui-fuzz-02:
#   1) Upstream Makefile build check (-Wall -Wextra -Werror -fsanitize=address,undefined)
#   2) Case A (process_xevent_map): client maps window 0 and immediately destroys it before agent pumps MapNotify.
#      - Before: XGetWindowAttributes fails unchecked; MSG_MAP (type 132) sends 4 bytes of 0xaa stack pattern (U22-UNINIT-OUT).
#      - After: MapNotify skipped cleanly; only MSG_UNMAP (133) + MSG_DESTROY (131) sent (rc=0).
#   3) Case B (handle_configure): client destroys window 0 while daemon sends MSG_CONFIGURE at log_level=1 (-v).
#      - Before: logs "configure msg ... (was -1431655766 -1431655766), w/h ... (was -1431655766 -1431655766)" (0xaaaaaaaa).
#      - After: skips bogus uninitialized log for dead window while still logging valid geometry for live window 1.
#   4) Regression: all agent protocol seeds pass with rc=0.
set -euo pipefail
H=/work/harness; B=/work/build; D=/deliverables
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"

T=$(mktemp -d /tmp/v-f02.XXXXXX)
trap 'rm -rf "$T"' EXIT

for KIND in main r43; do
    if [ "$KIND" = "main" ]; then
        cp -a "$B/agent-src-main" "$T/ga-stock-main"
        cp -a "$B/agent-src-main" "$T/ga-fix-main"
        INC="/src/qubes-gui-common/include"
        MINOR=9
    else
        cp -a "$B/agent-src-4.3.21" "$T/ga-stock-r43"
        cp -a "$B/agent-src-4.3.21" "$T/ga-fix-r43"
        INC="/usr/include"
        MINOR=7
    fi
    patch -d "$T/ga-fix-$KIND" -p1 < "$D/finding-02/patch/qubes-gui-agent-linux-f02-$KIND.patch"

    echo "=== Upstream Makefile compile check ($KIND + f02 patch, -Wall -Wextra -Werror -fsanitize=address,undefined) ==="
    if pkg-config --exists dbus-1 && [ -f /usr/include/qubesdb.h ]; then
        CFLAGS="-std=gnu2x -Wno-unknown-warning-option -O2 -fsanitize=address,undefined -I$INC" LDFLAGS="-fsanitize=address,undefined" \
            make -C "$T/ga-fix-$KIND/gui-agent" clean qubes-gui CC=clang >/dev/null
        ls -lh "$T/ga-fix-$KIND/gui-agent/qubes-gui"
    else
        PK="x11 xdamage xcomposite xcursor xfixes glib-2.0 gobject-2.0 vchan libpng"
        clang -std=gnu2x -O2 -g -Wall -Wextra -Werror -Wmissing-prototypes -Wstrict-prototypes \
            -fsanitize=address,undefined -I"$INC" -I"$T/ga-fix-$KIND/include" \
            $(pkg-config --cflags $PK) -c "$T/ga-fix-$KIND/gui-agent/vmside.c" -o "$T/vmside-$KIND.o"
        ls -lh "$T/vmside-$KIND.o"
    fi

    bash "$H/build-agent.sh" "$T/ga-stock-$KIND" "vf02-stock-$KIND" "$INC" >/dev/null
    bash "$H/build-agent.sh" "$T/ga-fix-$KIND" "vf02-fix-$KIND" "$INC" >/dev/null

    python3 "$H/mk-f01-seed.py" "$T/caseA-$KIND.bin" "$MINOR"
    python3 - "$T/caseB-$KIND.bin" "$MINOR" <<'PY'
import struct, sys
def rec(t, p=b""): return struct.pack("<BH", t, len(p)) + p
def msg(t, win, body=b""): return struct.pack("<III", t, win, len(body)) + body
minor = int(sys.argv[2])
hello = struct.pack("<I", (1 << 16) | minor) + struct.pack("<IIII", 1920, 1080, 24, 8101)
# Map window 1 (0x400002), destroy window 0 (0x400001), pump, then daemon sends MSG_CONFIGURE to dead 0x400001 and live 0x400002
CONFIGURE = 134
d = (rec(0, hello)
     + rec(2, bytes([1])) + rec(11, bytes([0])) + rec(1)
     + rec(0, msg(CONFIGURE, 0x400001, struct.pack("<iiIII", 50, 60, 200, 150, 0))
            + msg(CONFIGURE, 0x400002, struct.pack("<iiIII", 70, 80, 220, 160, 0)))
     + rec(1))
open(sys.argv[1], "wb").write(d)
PY
    cp "$T/caseA-$KIND.bin" "$T/caseB-$KIND.bin" "$D/finding-02/poc/"
done

rm -f /tmp/.X1-lock /tmp/.X11-unix/X1
Xvfb :1 -screen 0 1920x1080x24 -nolisten tcp -noreset > "$T/xvfb.log" 2>&1 &
XP=$!
for i in $(seq 1 100); do [ -S /tmp/.X11-unix/X1 ] && break; sleep 0.05; done
export DISPLAY=:1
export ASAN_OPTIONS=detect_leaks=0:allocator_may_return_null=1:max_malloc_fill_size=1048576
export UBSAN_OPTIONS=print_stacktrace=1:halt_on_error=1

for KIND in main r43; do
    echo "=== Case A: process_xevent_map on destroyed window ($KIND) ==="
    set +e
    U22_NO_KNOWN_SKIP=1 U22_TRACE=1 U22_AGENT_ARGS="-v" "$B/vf02-stock-$KIND/agent_fuzz" -detect_leaks=0 "$T/caseA-$KIND.bin" > "$T/outA-stock-$KIND.log" 2>&1
    rc_before=$?
    U22_NO_KNOWN_SKIP=1 U22_TRACE=1 U22_AGENT_ARGS="-v" "$B/vf02-fix-$KIND/agent_fuzz" -detect_leaks=0 "$T/caseA-$KIND.bin" > "$T/outA-fix-$KIND.log" 2>&1
    rc_after=$?
    set -e
    echo "--- BEFORE ($KIND, rc=$rc_before) ---"
    grep -a -E "U22-OUT|U22-UNINIT|SUMMARY|Executed" "$T/outA-stock-$KIND.log" || true
    echo "--- AFTER ($KIND, rc=$rc_after) ---"
    grep -a -E "U22-OUT|U22-UNINIT|SUMMARY|Executed" "$T/outA-fix-$KIND.log" || true

    echo "=== Case B: handle_configure on destroyed vs live window at log_level=1 ($KIND) ==="
    U22_AGENT_ARGS="-v" "$B/vf02-stock-$KIND/agent_fuzz" -detect_leaks=0 "$T/caseB-$KIND.bin" > "$T/outB-stock-$KIND.log" 2>&1
    U22_AGENT_ARGS="-v" "$B/vf02-fix-$KIND/agent_fuzz" -detect_leaks=0 "$T/caseB-$KIND.bin" > "$T/outB-fix-$KIND.log" 2>&1
    echo "--- BEFORE ($KIND) ---"
    grep -a "configure msg" "$T/outB-stock-$KIND.log" || true
    echo "--- AFTER ($KIND) ---"
    grep -a "configure msg" "$T/outB-fix-$KIND.log" || true

    echo "=== Regression seed suite ($KIND patched) ==="
    mkdir -p "$T/reg-$KIND"
    SEEDS="/work/seeds-agent"
    [ "$KIND" = "r43" ] && SEEDS="/work/seeds-agent-r43"
    "$B/vf02-fix-$KIND/agent_fuzz" -runs=0 -detect_leaks=0 "$T/reg-$KIND" "$SEEDS" 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-"
done

kill $XP 2>/dev/null || true; wait $XP 2>/dev/null || true
rm -rf "$B"/vf02-*
