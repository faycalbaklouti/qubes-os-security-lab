#!/bin/sh
# Builds and runs the vPIC harness against the real source text.
# Usage: run.sh <xen source tree> [patch file for the "fixed" build]
set -eu
SRC=$1
FIX=${2:-}
HERE=$(cd "$(dirname "$0")" && pwd)
OUT=$HERE/out
mkdir -p "$OUT"
CFLAGS="-O2 -g -Wall -Wextra -Werror -Wno-unused-function -fsanitize=address,undefined"

extract() {
    # $1 = vpic.c, $2 = output dir
    s=$(grep -n '^#define VPIC_PRIO_NONE' "$1" | cut -d: -f1)
    e=$(grep -n '^static int cf_check vpic_intercept_pic_io' "$1" | cut -d: -f1)
    sed -n "${s},$((e - 1))p" "$1" > "$2/vpic_extract.inc"
    h=$SRC/xen/include/public/arch-x86/hvm/save.h
    s=$(grep -n '^struct hvm_hw_vpic {' "$h" | cut -d: -f1)
    sed -n "${s},\$p" "$h" | sed '/^};/q' > "$2/hvm_hw_vpic.inc"
}

mkdir -p "$OUT/pre" "$OUT/post"
extract "$SRC/xen/arch/x86/hvm/vpic.c" "$OUT/pre"
gcc $CFLAGS -I"$OUT/pre" -o "$OUT/harness-pre" "$HERE/harness.c"

echo "== unpatched, sequential"
"$OUT/harness-pre" && echo "exit 0" || echo "exit $?"
echo "== unpatched, replayed interleaving"
"$OUT/harness-pre" interleave && echo "exit 0" || echo "exit $?"

if [ -n "$FIX" ]; then
    cp "$SRC/xen/arch/x86/hvm/vpic.c" "$OUT/post/vpic.c"
    patch -s "$OUT/post/vpic.c" < "$FIX"
    extract "$OUT/post/vpic.c" "$OUT/post"
    gcc $CFLAGS -DFIXED -I"$OUT/post" -o "$OUT/harness-post" "$HERE/harness.c"
    echo "== patched, sequential"
    "$OUT/harness-post" && echo "exit 0" || echo "exit $?"
    echo "== patched, both serial orders of the two vCPUs"
    "$OUT/harness-post" interleave && echo "exit 0" || echo "exit $?"
fi
