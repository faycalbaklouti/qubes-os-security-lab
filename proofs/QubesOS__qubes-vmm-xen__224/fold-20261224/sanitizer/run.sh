#!/bin/bash
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
label=$1
src=$(realpath "$2")
build=$here/build-$label
rm -rf "$build"
mkdir -p "$build"
"$here/mk_includes.sh" "$src" "$build/inc"

san="-fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer -g -O1"
strict="-std=gnu99 -Wall -Wextra -Werror"
echo "== arm $label: $2"
echo "gcc: $(gcc --version | head -1)"
sha256sum "$src/tools/libs/vchan/init.c" "$src/tools/libs/vchan/io.c" | sed "s#$src/##"
for f in init io; do
    echo "-- compile tools/libs/vchan/$f.c: $strict -Wno-error=sign-compare $san"
    gcc -c $strict -Wno-error=sign-compare $san -I"$build/inc" -I"$src/tools/libs/vchan" \
        "$src/tools/libs/vchan/$f.c" -o "$build/$f.o" 2> "$build/$f.warn" || { cat "$build/$f.warn"; echo "COMPILE FAILED $f"; exit 3; }
    echo "   warnings: $(grep -c 'warning:' "$build/$f.warn") (all -Wsign-compare: $(grep -c 'Wsign-compare' "$build/$f.warn")) at lines $(grep 'warning:' "$build/$f.warn" | sed -E 's/.*\.c:([0-9]+):.*/\1/' | tr '\n' ' ')"
done
echo "-- compile stubs.c harness.c: $strict $san"
gcc -c $strict $san -I"$build/inc" "$here/stubs.c" -o "$build/stubs.o" || exit 3
gcc -c $strict $san -I"$build/inc" "$here/harness.c" -o "$build/harness.o" || exit 3
gcc $san "$build/init.o" "$build/io.o" "$build/stubs.o" "$build/harness.o" -o "$build/t" || exit 3

export ASAN_OPTIONS=malloc_fill_byte=190:max_malloc_fill_size=4096:exitcode=86:detect_leaks=1
export UBSAN_OPTIONS=halt_on_error=1:print_stacktrace=1:exitcode=87
echo "ASAN_OPTIONS=$ASAN_OPTIONS"
pass=0; total=0
for s in evt-open evt-bind gnt-open gnt-ring gnt-read gnt-write xs-open xs-tx ok ok-big ok-inpage cli-xs cli-evt cli-map; do
    "$build/t" "$s" > "$build/$s.out" 2> "$build/$s.err"
    rc=$?
    total=$((total + 1))
    [ $rc = 0 ] && pass=$((pass + 1))
    echo "[$s] exit=$rc"
    sed 's/^/    /' "$build/$s.out"
    grep -E '^stub:|ERROR: AddressSanitizer|runtime error|^SUMMARY|#[0-5] ' "$build/$s.err" | sed -E 's/==[0-9]+==//; s/0x[0-9a-f]{12} /ADDR /; s/(bp|sp) 0x[0-9a-f]+/\1 ADDR/g; s#'"$src"'/##; s/^/    /' | head -12
done
echo "== arm $label: $pass of $total scenarios exit 0 (86 = AddressSanitizer report, 87 = UBSan report, 1 = harness check failed)"
