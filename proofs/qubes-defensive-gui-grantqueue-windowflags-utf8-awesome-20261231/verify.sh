#!/bin/sh
# Verifies the patch bundle. It rebuilds the patched trees from the patches,
# compares their tree hashes with trees.json, and runs every harness against
# the base tree (which must fail) and the patched tree (which must pass).
#
# usage: QUBES_REPOS_DIR=/path/to/checkouts sh verify.sh
#
# QUBES_REPOS_DIR holds checkouts of qubes-gui-daemon, qubes-gui-agent-linux,
# qubes-gui-common and qubes-desktop-linux-awesome. The checkouts are only
# cloned, never modified.
# Needs git, gcc with AddressSanitizer, python3, the Xlib and xcb headers and
# a Lua 5.3 library or interpreter. Without Xvfb and xprop one step is skipped.
set -u

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:?set QUBES_REPOS_DIR}"
export TMPDIR=/tmp
RUN="$(mktemp -d /tmp/verify-gui-awesome.XXXXXX)"
trap 'rm -rf "$RUN"' EXIT

H="$OUT/harnesses"
GUI_COMMON="$REPOS_DIR/qubes-gui-common/include"
CFLAGS="-Wall -Wextra -Werror -g -O1 -fsanitize=address,undefined -fno-sanitize-recover=all -fno-omit-frame-pointer"
UNEXPECTED=0
CHECKED=0

json() { # REPO KEY
    python3 -c 'import json, sys
print(json.load(open(sys.argv[1]))["repos"][sys.argv[2]][sys.argv[3]])' \
        "$OUT/trees.json" "$1" "$2"
}

prepare() { # REPO
    repo="$1"
    base="$(json "$repo" base_commit)"
    git clone -q "$REPOS_DIR/$repo" "$RUN/base/$repo" || return 1
    git -C "$RUN/base/$repo" checkout -q --detach "$base" || return 1
    git clone -q "$RUN/base/$repo" "$RUN/fix/$repo" || return 1
    for patch in "$OUT/patches/$repo"/*.patch; do
        GIT_COMMITTER_NAME=verify GIT_COMMITTER_EMAIL=verify@example.invalid \
            git -C "$RUN/fix/$repo" -c commit.gpgsign=false am -q "$patch" || return 1
    done
    for kind in base fix; do
        tree="$(git -C "$RUN/$kind/$repo" rev-parse 'HEAD^{tree}')"
        if [ "$kind" = base ]; then want="$(json "$repo" base_tree)"; else want="$(json "$repo" patched_tree)"; fi
        if [ "$tree" = "$want" ]; then
            echo "  $repo $kind tree $tree: matches trees.json"
        else
            echo "  $repo $kind tree $tree: DIFFERS from trees.json ($want)"
            UNEXPECTED=$((UNEXPECTED + 1))
        fi
    done
}

# Print the interesting lines of a failed run.
show() { # OUTFILE ERRFILE
    sed -e 's/^/    /' "$1"
    sed -e 's/^==[0-9]*==//' "$2" \
        | grep -E 'ERROR: AddressSanitizer|SUMMARY: |runtime error' \
        | sed -e 's/ on address .*//' | head -n 3 | sed -e 's/^/    | /'
}

# Run COMMAND on the base and on the fixed tree. The base run must fail and the
# fixed run must pass.
expect_fix() { # TITLE RUNNER ARGS...
    title="$1"; shift
    echo "== $title"
    CHECKED=$((CHECKED + 1))
    for arm in base fix; do
        ARM="$arm" "$@" >"$RUN/out" 2>"$RUN/err"
        rc=$?
        if [ "$arm" = base ]; then want="fail"; else want="pass"; fi
        if [ $rc -eq 0 ]; then got=pass; else got=fail; fi
        if [ "$got" = "$want" ]; then verdict="as expected"; else verdict="UNEXPECTED"; UNEXPECTED=$((UNEXPECTED + 1)); fi
        echo "  $arm tree: $got (exit $rc), $verdict"
        show "$RUN/out" "$RUN/err"
    done
}

# Build the C harness NAME against the tree of $ARM and run it.
# usage: c_harness NAME SOURCE-FILE "FUNCTIONS" "INCLUDE-DIRS" "EXTRA-SOURCES" "LIBS"
# SOURCE-FILE and the directories are relative to the tree of the arm.
c_harness() {
    name="$1"; src="$2"; funcs="$3"; incdirs="$4"; extra="$5"; libs="$6"
    tree="$RUN/$ARM"
    inc="$RUN/inc/$ARM"
    mkdir -p "$inc" "$RUN/bin"
    for f in $funcs; do
        sh "$H/extract.sh" "$tree/$src" "$f" >"$inc/$f.inc" || return 3
    done
    flags=""
    for d in $incdirs; do flags="$flags -I$tree/$d"; done
    sources=""
    for s in $extra; do sources="$sources $tree/$s"; done
    # shellcheck disable=SC2086
    if ! gcc $CFLAGS -I"$H" -I"$H/stubs" -I"$inc" -I"$GUI_COMMON" $flags \
        "$H/$name.c" $sources $libs -o "$RUN/bin/$ARM-$name" >"$RUN/build.log" 2>&1; then
        echo "build failed:"
        head -n 8 "$RUN/build.log"
        return 3
    fi
    ASAN_OPTIONS=detect_leaks=0 "$RUN/bin/$ARM-$name"
}

lua_harness() {
    for lua in lua5.4 lua5.3 lua luajit; do
        if command -v "$lua" >/dev/null 2>&1; then
            "$lua" "$H/qubes-lua.lua" "$RUN/$ARM/qubes-desktop-linux-awesome/qubes.lua.in"
            return
        fi
    done
    gcc -Wall -Wextra -Werror -o "$RUN/bin/luarun" "$H/luarun.c" -l:liblua5.3.so.0 || return 3
    "$RUN/bin/luarun" "$H/qubes-lua.lua" "$RUN/$ARM/qubes-desktop-linux-awesome/qubes.lua.in"
}

icon_harness() {
    python3 "$H/icon-sender-mask.py" "$RUN/$ARM/qubes-gui-agent-linux/window-icon-updater/icon-sender"
}

# The test that comes with the patches, built against the encoding.c of $ARM.
encoding_test() {
    T="$RUN/fix/qubes-gui-agent-linux/gui-agent"
    gcc $CFLAGS -I"$T/../include" "$T/tests/test-encoding.c" \
        "$RUN/$ARM/qubes-gui-agent-linux/gui-agent/encoding.c" \
        -o "$RUN/bin/$ARM-test-encoding" || return 3
    ASAN_OPTIONS=detect_leaks=0 "$RUN/bin/$ARM-test-encoding" 2>&1
}

main() {
    echo "bundle: $(python3 -c 'import json, sys
print(json.load(open(sys.argv[1]))["bundle"])' "$OUT/trees.json")"
    echo "tools: $(gcc --version | head -n 1), $(python3 --version), $(git --version)"
    echo
    echo "== trees"
    for repo in qubes-gui-daemon qubes-gui-agent-linux qubes-desktop-linux-awesome; do
        prepare "$repo" || { echo "  preparing $repo failed"; return 1; }
    done
    echo

    D=qubes-gui-daemon
    A=qubes-gui-agent-linux
    DINC="$D/gui-daemon $D/include"
    expect_fix "qubes-guid mkwindow(): format 32 properties get longs" \
        c_harness mkwindow-format32 "$D/gui-daemon/xside.c" "mkwindow" "$DINC" "" "-lX11"
    expect_fix "qubes-guid: docked icons embed again after a tray restart" \
        c_harness dock-after-tray-restart "$D/gui-daemon/xside.c" \
        "dock_all_windows process_xevent_xembed" "$DINC" "$D/common/list.c" "-lX11"
    expect_fix "qubes-guid: DEMANDS_ATTENTION unset reaches the window manager" \
        c_harness demands-attention-unset "$D/gui-daemon/xside.c" "handle_wmflags" "$DINC" "" "-lX11"
    expect_fix "qubes-guid: WM_TRANSIENT_FOR cleanup and the top edge check" \
        c_harness transient-and-offscreen "$D/gui-daemon/xside.c" \
        "check_window_references force_on_screen" "$DINC" "$D/common/list.c" "-lX11"
    expect_fix "qubes-guid: UTF-8 characters from plane 16 in titles" \
        c_harness utf8-plane16 "$D/gui-daemon/xside.c" \
        "validate_utf8_char sanitize_string_from_vm" "" "" ""
    expect_fix "qubes-gui handle_window_flags(): _NET_WM_STATE list" \
        c_harness window-flags-overflow "$A/gui-agent/vmside.c" \
        "flags_from_atom handle_window_flags" "" "" "-lX11"
    expect_fix "xorg input module: queue a window dump only after the checks" \
        c_harness grant-queue-desync "$A/xf86-input-mfndev/src/qubes.c" \
        "dump_window_grant_refs" "" "" ""
    expect_fix "qubes-gui encoding.c: test added with the patches" encoding_test
    expect_fix "icon-sender: legacy icon masks" icon_harness
    expect_fix "qubes.lua: border colors and failing xprop" lua_harness

    echo "== make check in the patched qubes-gui-agent-linux tree"
    CHECKED=$((CHECKED + 1))
    if make -C "$RUN/fix/$A/gui-agent" check >"$RUN/out" 2>&1; then
        echo "  make check: pass"
    else
        echo "  make check: FAIL"
        UNEXPECTED=$((UNEXPECTED + 1))
        tail -n 5 "$RUN/out" | sed -e 's/^/    /'
    fi

    echo "== xprop exit status for the qubes.lua check"
    if command -v xvfb-run >/dev/null 2>&1 && command -v xprop >/dev/null 2>&1; then
        CHECKED=$((CHECKED + 1))
        status="$(xvfb-run -a sh -c '
            xprop -root WM_NAME >/dev/null 2>&1; echo "window without the property: exit $?"
            xprop -id 0x1234567 WM_NAME >/dev/null 2>&1; echo "window that is gone: exit $?"' 2>/dev/null)"
        echo "$status" | sed -e 's/^/  /'
        case "$status" in
        *"property: exit 0"*"gone: exit 1"*) ;;
        *) echo "  UNEXPECTED"; UNEXPECTED=$((UNEXPECTED + 1)) ;;
        esac
    else
        echo "  skipped: needs xvfb-run and xprop"
    fi

    echo
    if [ "$UNEXPECTED" -eq 0 ]; then
        echo "RESULT: $CHECKED checks, every base tree failed and every patched tree passed as expected"
        return 0
    fi
    echo "RESULT: $UNEXPECTED unexpected outcomes"
    return 1
}

main >"$RUN/log" 2>&1
rc=$?
sed -e "s#$RUN#\$RUN#g" -e "s#$OUT#\$OUT#g" "$RUN/log"
exit $rc
