#!/bin/bash
# usage: qemu_build_run.sh
#
# Builds qemu_harness.c against the real is_igd_vga_passthrough() of QEMU 9.0.2
# (release4.3 stubdomain) and 11.1.3 (main), before and after patch 0022. The
# trees in work/qemu-src/q902-quilt and q1113-quilt are what quilt push -a
# produced with the whole series, 0022 included. The "before" header is the
# after header with 0022 reverted. XenHostPCIDevice and the PCI class and vendor
# macros come from each tree's own headers.
set -u
W=<workdir>
H=$W/harness
Q=$W/work/qemu-src
P22=$W/qubes-stubdom-linux/0022-hw-xen-only-consider-0000-00-02.0-an-IGD.patch
mkdir -p "$H/bin" "$H/out" "$H/qemu-inc"

gen_stub() {
    local tree=$1 out=$2
    mkdir -p "$out/hw/xen"
    python3 - "$tree" "$out/hw/xen/xen-host-pci-device.h" <<'PY'
import re
import sys

tree, out = sys.argv[1], sys.argv[2]
dev = open(tree + "/hw/xen/xen-host-pci-device.h").read()
pci = open(tree + "/include/hw/pci/pci.h").read()
ids = open(tree + "/include/hw/pci/pci_ids.h").read()
parts = ["#include <stdint.h>", "#include <stdbool.h>"]
parts.append(re.search(r"(?m)^typedef uint64_t pcibus_t;", pci).group(0)
             if re.search(r"(?m)^typedef uint64_t pcibus_t;", pci)
             else "typedef uint64_t pcibus_t;")
parts.append(re.search(r"(?m)^#define PCI_NUM_REGIONS .*$", pci).group(0))
for name in ("PCI_CLASS_DISPLAY_VGA", "PCI_CLASS_DISPLAY_OTHER", "PCI_VENDOR_ID_INTEL"):
    parts.append(re.search(r"(?m)^#define " + name + r"\s.*$", ids).group(0))
for name in ("XenHostPCIIORegion", "XenHostPCIDevice"):
    m = re.search(r"typedef struct " + name + r" \{.*?\} " + name + r";", dev, re.S)
    parts.append(m.group(0))
open(out, "w").write("\n".join(parts) + "\n")
PY
}

run_variant() {
    local label=$1 tree=$2 hdr=$3
    local inc="$H/qemu-inc/$label"
    rm -rf "$inc"
    gen_stub "$tree" "$inc"
    cp "$hdr" "$inc/hw/xen/xen_igd.h"
    gcc -std=gnu99 -g -O0 -fsanitize=address,undefined -fno-sanitize-recover=undefined \
        -Wall -Wextra -Wno-unused-parameter -I"$inc" "$H/qemu_harness.c" \
        -o "$H/bin/q-$label" > "$H/out/q-$label.build.log" 2>&1 || {
        echo "BUILD FAIL $label"; head -20 "$H/out/q-$label.build.log"; return 1; }
    "$H/bin/q-$label" > "$H/out/q-$label.run.log" 2>&1
    printf '%-26s exit=%d  PASS=%d FAIL=%d\n' "$label" $? \
        "$(grep -c '^RESULT .* PASS' "$H/out/q-$label.run.log")" \
        "$(grep -c '^RESULT .* FAIL' "$H/out/q-$label.run.log")"
}

for pair in "qemu9.0.2:q902-quilt" "qemu11.1.3:q1113-quilt"; do
    ver=${pair%%:*}; tree=$Q/${pair##*:}
    after=$tree/include/hw/xen/xen_igd.h
    before=$H/qemu-inc/$ver-before-xen_igd.h
    cp "$after" "$before"
    patch -R -s "$before" < "$P22"
    run_variant "$ver-before" "$tree" "$before"
    run_variant "$ver-after" "$tree" "$after"
done
