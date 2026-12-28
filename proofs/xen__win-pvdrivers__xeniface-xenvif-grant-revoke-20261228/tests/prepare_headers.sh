#!/bin/sh
# Copy the drivers' real ring.h and netif.h with only the three #include lines
# that need the full Windows xen.h tree removed, and prove nothing else changed.
set -eu
SRC=${1:?xenvif checkout}
DST=${2:?output directory}
mkdir -p "$DST/io"
for f in ring.h netif.h; do
    grep -v '^#include "\.\./xen\.h"$\|^#include "\.\./xen-compat\.h"$\|^#include "\.\./grant_table\.h"$' \
        "$SRC/include/xen/public/io/$f" > "$DST/io/$f"
    removed=$(diff "$SRC/include/xen/public/io/$f" "$DST/io/$f" | grep -c '^<' || true)
    other=$(diff "$SRC/include/xen/public/io/$f" "$DST/io/$f" | grep -c '^>' || true)
    echo "$f: $removed include line(s) removed, $other line(s) added"
    [ "$other" = 0 ]
done
