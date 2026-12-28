#!/bin/sh
# build-libxl.sh <build-tree> <source-tree> <outdir>
#
# Rebuild libxenlight.a with ASan+UBSan from <source-tree>/tools/libs/light
# (only the libxl sources are taken from <source-tree>; everything else comes
# from the prepared <build-tree>) and store it in <outdir>.
#
# The libxl compile flags of the Xen tools build (-Wall -Werror, ...) stay in
# force; ASan/UBSan are appended on top.
set -eu
BUILD=$(cd "$1" && pwd)
SRC=$(cd "$2" && pwd)
mkdir -p "$3"
OUT=$(cd "$3" && pwd)
LIGHT=$BUILD/tools/libs/light

# Take the libxl sources from the tree under test.  --checksum leaves files that
# are byte-identical alone; --no-times gives every file that does change a fresh
# mtime, otherwise make keeps an older object when a source is reverted.
rsync -rlpgoD --no-times --checksum --exclude '.*' --exclude '*.o' --exclude '*.opic' \
    --include '*.c' --include '*.h' --include '*.idl' --include '*.y' --include '*.l' \
    --include '*.pl' --include '*.py' --exclude '*' \
    "$SRC/tools/libs/light/" "$LIGHT/"

SAN="-g -fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer -O1"
# Always rebuild from scratch: make's timestamp logic would keep an object that
# was built from a different variant's sources.
rm -f "$LIGHT"/*.o "$LIGHT"/*.opic "$LIGHT"/libxenlight.a "$LIGHT"/libxenlight.so*
make -C "$LIGHT" -j16 debug=n APPEND_CFLAGS="$SAN" libxenlight.a >"$OUT/build.log" 2>&1 \
    || { tail -40 "$OUT/build.log"; exit 1; }
cp "$LIGHT/libxenlight.a" "$OUT/libxenlight.a.new"
mv -f "$OUT/libxenlight.a.new" "$OUT/libxenlight.a"
for m in libxl_qmp.o libxl_pci.o libxl_internal.o; do
    printf '%s %s\n' "$m" "$(ar p "$OUT/libxenlight.a" "$m" | md5sum | cut -c1-12)"
done > "$OUT/members.md5"
echo "build-libxl: $OUT/libxenlight.a ($(ls -l "$OUT/libxenlight.a" | awk '{print $5}') bytes)"
