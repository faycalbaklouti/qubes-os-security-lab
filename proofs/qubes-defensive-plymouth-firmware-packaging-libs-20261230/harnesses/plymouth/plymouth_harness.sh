#!/bin/bash
# Builds the patched plymouth sources and runs two C programs against them.
#
# The patches of REPO_DIR are applied, in the order of the spec, to the plymouth
# tarball that .qubesbuilder fetches. git apply refuses a hunk with a wrong line
# count. keyboard_harness.c includes the patched ply-keyboard.c and calls its
# on_key_event(); string_length_harness.c includes the patched
# script-lib-string.c and calls script_lib_string_length().
# The harness files are built with -Wall -Wextra -Werror and the address and
# undefined behaviour sanitizers. The libply and script sources are plymouth's
# own and are built without warnings. -Wno-cast-function-type and
# -Wno-format-truncation are only for plymouth's own code in the harness files.
#
# REPO_DIR       checkout of qubes-plymouth
# VERIFY_TMP     scratch directory (the tarball is kept there)
# PLYMOUTH_TARBALL  optional path of plymouth-VERSION.tar.bz2, otherwise it is fetched
HERE="$(cd "$(dirname "$0")" && pwd)"
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/plymouthXXXXXX")"
trap 'rm -rf "$WORK"' EXIT
FAILED=0
export ASAN_OPTIONS=detect_leaks=0

result() {
    if [ "$1" = ok ]; then echo "    ok     $2"; else echo "    FAIL   $2"; [ -n "$3" ] && echo "         ${3//$WORK/<work>}"; FAILED=$((FAILED + 1)); fi
}

VERSION="$(cat "$REPO_DIR/version")"
TARBALL="plymouth-$VERSION.tar.bz2"
CACHED="${VERIFY_TMP:-${TMPDIR:-/tmp}}/$TARBALL"
if [ -n "$PLYMOUTH_TARBALL" ]; then cp "$PLYMOUTH_TARBALL" "$WORK/$TARBALL"
elif [ -f "$CACHED" ]; then cp "$CACHED" "$WORK/$TARBALL"
else
    curl -fsSL -o "$WORK/$TARBALL" "https://gitlab.freedesktop.org/plymouth/plymouth/-/archive/$VERSION/$TARBALL" \
        && cp "$WORK/$TARBALL" "$CACHED"
fi
if [ "$(sha512sum "$WORK/$TARBALL" | cut -d' ' -f1)" != "$(cut -d' ' -f1 "$REPO_DIR/$TARBALL.sha512")" ]; then
    echo "    the plymouth tarball is missing or does not match $TARBALL.sha512"
    exit 1
fi
tar -C "$WORK" -xjf "$WORK/$TARBALL"
SRC="$WORK/plymouth-$VERSION"

# the patches of the spec, in its order
PATCHES="$(grep -iE '^patch[0-9]+:' "$REPO_DIR/plymouth.spec.in" | sed -e 's/^[^:]*:[[:space:]]*//')"
COUNT=0
for p in $PATCHES; do
    if ! out="$(cd "$SRC" && git apply -p1 "$REPO_DIR/$p" 2>&1)"; then
        result fail "patch $p applies" "$out"
        exit 1
    fi
    COUNT=$((COUNT + 1))
done
result ok "the $COUNT patches of the spec apply, every hunk has the right line count"

# build inputs that configure and make would write
cat > "$WORK/config.h" <<'EOF'
#define _GNU_SOURCE 1
#define PLYMOUTH_LOG_DIRECTORY "/var/log"
#define PLYMOUTH_RUNTIME_DIR "/run/plymouth"
#define PLYMOUTH_TIME_DIRECTORY "/var/lib/plymouth"
#define PLYMOUTH_SPOOL_DIRECTORY "/var/spool/plymouth"
#define PLYMOUTH_PLUGIN_PATH "/usr/lib/plymouth"
#define PLYMOUTH_THEME_PATH "/usr/share/plymouth/themes"
#define PLYMOUTH_POLICY_DIR "/usr/share/plymouth"
#define PLYMOUTH_CONF_DIR "/etc/plymouth"
#define PLYMOUTH_IMAGE_DIR "/usr/share/plymouth"
#define PLYMOUTH_DRM_ESCROW_DIRECTORY "/run/plymouth"
#define PLYMOUTH_VERSION "test"
#define PLY_ENABLE_TRACING 0
EOF
SCRIPT="$SRC/src/plugins/splash/script"
sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\(.*\)/  "\1\\n"/g' \
    -e '1istatic const char* script_lib_string_string =' -e '$a;' \
    "$SCRIPT/script-lib-string.script" > "$WORK/script-lib-string.script.h"

LIBPLY="$SRC/src/libply"
INC="-I$WORK -I$SRC/src -I$LIBPLY -I$SRC/src/libply-splash-core -I$SCRIPT"
SAN="-fsanitize=address,undefined"
for f in "$LIBPLY"/ply-{buffer,list,utils,logger,event-loop,hashtable}.c "$SCRIPT"/script-{object,execute,parse,scan}.c; do
    gcc -g -c -w $SAN $INC "$f" -o "$WORK/$(basename "${f%.c}").o" || { echo "cannot build $f"; exit 1; }
done
OBJS="$(ls "$WORK"/*.o)"
WARN="-Wall -Wextra -Werror -Wno-cast-function-type -Wno-format-truncation -Wno-unused-parameter"
gcc -g $WARN $SAN $INC -c "$HERE/keyboard_harness.c" -o "$WORK/h-keyboard.o" || { echo "cannot build keyboard_harness.c"; exit 1; }
gcc $SAN "$WORK/h-keyboard.o" $OBJS -o "$WORK/keyboard" -ldl -lm -Wl,--unresolved-symbols=ignore-all || exit 1
gcc -g $WARN $SAN $INC -c "$HERE/string_length_harness.c" -o "$WORK/h-string.o" || { echo "cannot build string_length_harness.c"; exit 1; }
gcc $SAN "$WORK/h-string.o" $OBJS -o "$WORK/string_length" -ldl -lm \
    -Wl,--wrap=script_obj_as_string -Wl,--unresolved-symbols=ignore-all || exit 1

# keyboard: the CSI sequence handling of on_key_event()
# key LABEL EXPECTED FIRST [SECOND]: the output of the harness for the input
key() {
    local label="$1" want="$2"
    shift 2
    local got rc
    got="$("$WORK/keyboard" "$@" 2>&1)"
    rc=$?
    if [ "$got" = "$want" ]; then result ok "$label"; else result fail "$label" "expected '$want', got '${got:0:160}', exit status $rc"; fi
}
key "an incomplete CSI sequence is left in the buffer and on_key_event returns" \
    "left=3 received=" "$(printf '\033[1')"
key "the rest of a CSI sequence completes it in the next read" \
    "left=0 received=1b5b316d" "$(printf '\033[1')" "m"
key "text before an incomplete CSI sequence is delivered" \
    "left=3 received=78" "$(printf 'x\033[1')"
key "a complete CSI sequence is delivered" \
    "left=0 received=781b5b327e" "$(printf 'x\033[2~')"
key "a function key is delivered" \
    "left=0 received=1b5b5b41" "$(printf '\033[[A')"
key "plain text is delivered" \
    "left=0 received=6162" "ab"

# string length
want=$'length of a string: 5\nresult without a string: null'
got="$("$WORK/string_length" 2>&1)"
rc=$?
if [ "$got" = "$want" ]; then result ok "String.Length returns the length, and null when there is no string"
else result fail "String.Length returns the length, and null when there is no string" "exit status $rc, $(printf '%s' "$got" | head -3 | tr '
' ' ' | cut -c1-200)"; fi

if [ "$FAILED" -eq 0 ]; then echo "    all checks passed"; else echo "    $FAILED checks failed"; fi
[ "$FAILED" -eq 0 ]
