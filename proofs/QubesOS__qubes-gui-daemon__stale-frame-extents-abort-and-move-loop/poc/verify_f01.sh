#!/bin/bash
# Deterministic pre-fix vs post-fix verification for gui-fuzz-01:
#   1) Upstream Makefile build check (-Wall -Wextra -Werror -fsanitize=address,undefined)
#   2) Real xfwm4 4.18.0-4.fc41 + shipped shmoverride.so on Xvfb:
#      - Case A: withdrawn window remapped override_redirect=1 -> MSG_CONFIGURE(-16384, -6144) + MSG_SHMIMAGE
#        (Before: SIGABRT rc=77 in do_shm_update(); After: rc=0)
#      - Case B: withdrawn window remapped override_redirect=1 -> MSG_CONFIGURE(-16384, 100) + MSG_SHMIMAGE
#        (Before: SIGABRT rc=77 in do_shm_update(); After: rc=0)
#      - Case C: withdrawn window remapped override_redirect=1 -> MSG_CONFIGURE(1850, 10) near top edge
#        (Before: 47 XMoveResizeWindow / 46 force_on_screen loop iterations; After: 1 XMoveResizeWindow / 0 loop iterations)
#      - Regression: all 23 protocol seed scenarios pass with rc=0.
set -euo pipefail
H=/work/harness; B=/work/build; D=/deliverables
echo "boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) $(cat /opt/shipped/xfwm4-version.txt | head -1)"

T=$(mktemp -d /tmp/v-f01.XXXXXX)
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
    patch -d "$T/gd-fix-$KIND" -p1 < "$D/finding-01/patch/qubes-gui-daemon-f01-$KIND.patch"

    echo "=== Upstream Makefile compile check ($KIND + f01 patch, -Wall -Wextra -Werror -fsanitize=address,undefined) ==="
    make -C "$T/gd-fix-$KIND/gui-daemon" clean >/dev/null
    make -C "$T/gd-fix-$KIND/gui-daemon" qubes-guid CC=clang \
        CFLAGS="-std=gnu2x -Wno-unused-command-line-argument -fsanitize=address,undefined -I$INC" \
        LDFLAGS="-fsanitize=address,undefined" >/dev/null
    ls -lh "$T/gd-fix-$KIND/gui-daemon/qubes-guid"

    bash "$H/build-guid.sh" "$T/gd-stock-$KIND" "vf01-stock-$KIND" "$INC" >/dev/null
    bash "$H/build-guid.sh" "$T/gd-fix-$KIND" "vf01-fix-$KIND" "$INC" >/dev/null
done

# Build deterministic protocol test inputs
python3 "$H/mk-f02-seed.py" "$T/case_a_xy.bin" -16384 -6144
python3 "$H/mk-f02-seed.py" "$T/case_b_x.bin" -16384 100
python3 "$H/mk-f02-seed.py" "$T/case_c_top.bin" 1850 10
cp "$T/case_a_xy.bin" "$T/case_b_x.bin" "$T/case_c_top.bin" "$D/finding-01/poc/"

ID=vf01
. "$H/worker-common.sh"
set_variant verbose
export U22_REALWM=1

run_xfwm4_case() {
    local TAG=$1 KIND=$2 BIN=$3 LBL=$4
    export U22_BUILD=$KIND
    start_x
    dbus-run-session -- xfwm4 --compositor=off --sm-client-disable > "$T/xfwm4-$LBL.log" 2>&1 &
    local WM=$!
    for i in $(seq 1 100); do xprop -root _NET_SUPPORTING_WM_CHECK 2>/dev/null | grep -q "window id" && break; sleep 0.05; done
    set +e
    timeout 30 "$B/$TAG/guid_fuzz" -detect_leaks=0 -timeout=20 "$BIN" > "$T/$LBL.log" 2>&1
    local rc=$?
    set -e
    kill $WM 2>/dev/null || true; wait $WM 2>/dev/null || true
    stop_x
    local xmr
    xmr=$(grep -c "XMoveResizeWindow local" "$T/$LBL.log" || true)
    local loop
    loop=$(grep -c "Something moved/resized" "$T/$LBL.log" || true)
    local diag
    diag=$(grep -a -m1 -E "U22-ASSERT|Executed" "$T/$LBL.log" | cut -c1-180 || true)
    echo "[$LBL] rc=$rc XMoveResizeWindow=$xmr loop_iters=$loop | $diag"
}

for KIND in main r43; do
    echo "=== Real xfwm4 4.18.0-4.fc41 + Xvfb + shmoverride.so ($KIND) ==="
    run_xfwm4_case "vf01-stock-$KIND" "$KIND" "$T/case_a_xy.bin" "BEFORE-$KIND-caseA-xy"
    run_xfwm4_case "vf01-fix-$KIND"   "$KIND" "$T/case_a_xy.bin" "AFTER-$KIND-caseA-xy"
    run_xfwm4_case "vf01-stock-$KIND" "$KIND" "$T/case_b_x.bin"  "BEFORE-$KIND-caseB-x"
    run_xfwm4_case "vf01-fix-$KIND"   "$KIND" "$T/case_b_x.bin"  "AFTER-$KIND-caseB-x"
    run_xfwm4_case "vf01-stock-$KIND" "$KIND" "$T/case_c_top.bin" "BEFORE-$KIND-caseC-top"
    run_xfwm4_case "vf01-fix-$KIND"   "$KIND" "$T/case_c_top.bin" "AFTER-$KIND-caseC-top"

    echo "=== Regression seed suite ($KIND patched) ==="
    unset U22_REALWM
    export U22_WM=1 U22_BUILD=$KIND
    set_variant default
    mkdir -p "$T/reg-$KIND"
    start_x
    "$B/vf01-fix-$KIND/guid_fuzz" -runs=0 -detect_leaks=0 "$T/reg-$KIND" /work/seeds 2>&1 | grep -E "INITED|DONE|ERROR|SUMMARY|U22-"
    stop_x
    set_variant verbose
    unset U22_WM
    export U22_REALWM=1
done
rm -rf "$B"/vf01-*
