#!/bin/bash
set -u

if [ $# -ne 2 ]; then
    echo "Usage: $0 <qubes-pecheck source dir at fce643c> <EFI/BOOT/BOOTX64.EFI from the R4.3.2 ISO>" >&2
    exit 1
fi
SRC=$(readlink -f "$1")
BASE=$(readlink -f "$2")
HERE=$(dirname "$(readlink -f "$0")")
WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

echo "pecheck rerun $(date -u +%FT%TZ), $(gcc --version | head -1)"
cp -r "$SRC" "$WORK/src"
cd "$WORK/src" || exit 1
make CC=gcc CFLAGS='-O1 -g -Werror -fsanitize=address,undefined' pecheck test-winpe > "$WORK/build.log" 2>&1
echo "build rc=$?"
./test-winpe > "$WORK/test.log" 2>&1
echo "test-winpe rc=$? output-lines=$(wc -l < "$WORK/test.log")"
echo "base: $(sha256sum < "$BASE" | cut -d' ' -f1) $(stat --format=%s "$BASE") bytes"

python3 "$HERE/pe_mutate.py" "$BASE" overlap "$WORK/m-overlap.efi"
python3 "$HERE/pe_mutate.py" "$BASE" sizeofimage0 "$WORK/m-sizeofimage0.efi"
cp "$BASE" "$WORK/base.efi"
python3 - "$BASE" "$WORK/control-no-pe-signature.efi" <<'EOF'
import struct
import sys

b = bytearray(open(sys.argv[1], "rb").read())
pe = struct.unpack_from("<I", b, 0x3C)[0]
b[pe:pe + 4] = bytes(4)
open(sys.argv[2], "wb").write(b)
EOF

for f in base.efi control-no-pe-signature.efi m-overlap.efi m-sizeofimage0.efi; do
    for mode in "" "--strict"; do
        ./pecheck $mode "$WORK/$f" > "$WORK/out.log" 2>&1 < /dev/null
        rc=$?
        printf 'pecheck %-8s %-28s rc=%s output-lines=%s sanitizer-reports=%s\n' "$mode" "$f" "$rc" "$(wc -l < "$WORK/out.log")" "$(grep -c -E 'ERROR: AddressSanitizer|runtime error' "$WORK/out.log")"
    done
done
echo "PECHECK_RERUN_DONE"
