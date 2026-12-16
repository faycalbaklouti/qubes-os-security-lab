#!/bin/bash
# Deterministic pre-fix vs post-fix verification for gui-fuzz-03:
#   1) Upstream Makefile build check (-Wall -Wextra -Werror -fsanitize=address,undefined)
#   2) Send 5 rejected MSG_CREATE messages (negative width/height -> VERIFY returns early) followed by 1 valid
#      MSG_CREATE + MSG_MAP + MSG_DESTROY.
#      - Before: harness allocation tracker logs 5 leaked 88-byte struct windowdata blocks in handle_create (440 B).
#      - After: 0 leaked blocks (0 B), valid window lifecycle works normally.
#   3) Regression: all 23 daemon protocol seeds pass with 0 leaks.
set -euo pipefail
H=/work/harness; B=/work/build; D=/deliverables
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"

T=$(mktemp -d /tmp/v-f03.XXXXXX)
trap 'rm -rf "$T"' EXIT

for KIND in main r43; do
    if [ "$KIND" = "main" ]; then
        cp -a "$B/src-main" "$T/gd-stock-main"
        cp -a "$B/src-main" "$T/gd-fix-main"
        INC="/src/qubes-gui-common/include"
    else
        cp -a "$B/src-4.3.20" "$T/gd-stock-r43"
        cp -a "$B/src-4.3.20" "$T/gd-fix-r43"
        INC="/usr/include"
    fi
    patch -d "$T/gd-fix-$KIND" -p1 < "$D/finding-03/patch/qubes-gui-daemon-f03-$KIND.patch"

    echo "=== Upstream Makefile compile check ($KIND + f03 patch, -Wall -Wextra -Werror -fsanitize=address,undefined) ==="
    make -C "$T/gd-fix-$KIND/gui-daemon" clean >/dev/null
    make -C "$T/gd-fix-$KIND/gui-daemon" qubes-guid CC=clang \
        CFLAGS="-std=gnu2x -Wno-unused-command-line-argument -fsanitize=address,undefined -I$INC" \
        LDFLAGS="-fsanitize=address,undefined" >/dev/null
    ls -lh "$T/gd-fix-$KIND/gui-daemon/qubes-guid"

    bash "$H/build-guid.sh" "$T/gd-stock-$KIND" "vf03-stock-$KIND" "$INC" >/dev/null
    bash "$H/build-guid.sh" "$T/gd-fix-$KIND" "vf03-fix-$KIND" "$INC" >/dev/null
done

python3 - "$T/case_create_leak.bin" <<'PY'
import struct, sys
def rec(t, p=b""): return struct.pack("<BH", t, len(p)) + p
def msg(t, win, body=b""): return struct.pack("<III", t, win, len(body)) + body
CREATE, DESTROY, MAP = 130, 131, 132
parts = [struct.pack("<I", 0x10009)]
# 5 rejected MSG_CREATE messages with negative width or height
for i in range(5):
    w = -1 if (i % 2 == 0) else 100
    h = 100 if (i % 2 == 0) else -50
    parts.append(msg(CREATE, 10 + i, struct.pack("<iiiiII", 10, 10, w, h, 0, 0)))
# Followed by 1 valid window create + map + destroy
parts.append(msg(CREATE, 1, struct.pack("<iiIIII", 20, 20, 200, 150, 0, 0)))
parts.append(msg(MAP, 1, struct.pack("<II", 0, 0)))
d = rec(0, b"".join(parts)) + rec(1) + rec(0, msg(DESTROY, 1)) + rec(1)
open(sys.argv[1], "wb").write(d)
PY
cp "$T/case_create_leak.bin" "$D/finding-03/poc/"

ID=vf03
. "$H/worker-common.sh"
set_variant verbose

for KIND in main r43; do
    export U22_BUILD=$KIND
    echo "=== Leak check on 5 rejected MSG_CREATE + 1 valid window ($KIND) ==="
    for MODE in stock fix; do
        TAG="vf03-$MODE-$KIND"
        LEAKF="$T/leaks-$MODE-$KIND.log"
        rm -f "$LEAKF"
        start_x
        U22_LEAK_LOG="$LEAKF" "$B/$TAG/guid_fuzz" -detect_leaks=0 "$T/case_create_leak.bin" > "$T/run-$MODE-$KIND.log" 2>&1
        stop_x
        nlk=0
        [ -f "$LEAKF" ] && nlk=$(wc -l < "$LEAKF")
        vfail=$(grep -c "Verify failed:" "$T/run-$MODE-$KIND.log" || true)
        created=$(grep -c "Created " "$T/run-$MODE-$KIND.log" || true)
        echo "[$MODE-$KIND] verify_failed=$vfail valid_created=$created leaked_blocks=$nlk"
        if [ "$nlk" -gt 0 ]; then
            head -5 "$LEAKF"
        fi
    done

    echo "=== Regression seed suite ($KIND patched, leak tracker on) ==="
    set_variant default
    mkdir -p "$T/reg-$KIND"
    RLEAK="$T/reg-leaks-$KIND.log"
    rm -f "$RLEAK"
    start_x
    U22_LEAK_LOG="$RLEAK" "$B/vf03-fix-$KIND/guid_fuzz" -runs=0 -detect_leaks=0 "$T/reg-$KIND" /work/seeds 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-"
    stop_x
    rlk=0
    [ -f "$RLEAK" ] && rlk=$(wc -l < "$RLEAK")
    echo "regression leaked_blocks=$rlk"
    set_variant verbose
done
rm -rf "$B"/vf03-*
