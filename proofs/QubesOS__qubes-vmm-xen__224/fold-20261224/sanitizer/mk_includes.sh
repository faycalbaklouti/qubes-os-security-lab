#!/bin/bash
set -euo pipefail
xen=$(realpath "$1") inc=$2
rm -rf "$inc"
mkdir -p "$inc/xen/foreign" "$inc/xen/libelf" "$inc/acpi"
for f in "$xen"/xen/include/public/*.h; do ln -s "$f" "$inc/xen/"; done
for d in "$xen"/xen/include/public/*/; do ln -s "$d" "$inc/xen/"; done
ln -s "$xen/tools/include/xen-sys/Linux" "$inc/xen/sys"
for f in "$xen"/xen/include/xen/libelf/*.h; do ln -s "$f" "$inc/xen/libelf/"; done
for f in "$xen"/xen/include/acpi/ac*.h "$xen"/xen/include/acpi/platform "$xen"/xen/include/acpi/platform/*.h; do ln -s "$f" "$inc/acpi/"; done
for arch in x86_32 x86_64; do
    (cd "$inc/xen/foreign" && python3 "$xen/tools/include/xen-foreign/mkheader.py" "$arch" "$arch.h" "$xen/xen/include/public/arch-x86/xen-$arch.h" "$xen/xen/include/public/arch-x86/xen.h" "$xen/xen/include/public/xen.h")
    sed 's/(__align8__ \(uint64_t\))/(\1)/g' -i "$inc/xen/foreign/$arch.h"
done
for h in "$xen"/tools/include/*.h; do ln -s "$h" "$inc/"; done
ln -s "$xen/tools/include/xen-tools" "$inc/xen-tools"
