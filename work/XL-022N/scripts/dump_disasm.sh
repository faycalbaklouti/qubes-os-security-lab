#!/bin/bash
set -euo pipefail
VER=$1
for sym in "/usr/lib/debug/xen-syms-$VER" "/usr/lib/debug/xen-syms-$VER~debug"; do
    echo "============================================================"
    echo "BINARY: $sym"
    sha256sum "$sym"
    for fn in unmap_domain_pirq destroy_irq msi_free_irq pirq_guest_unbind pci_clean_dpci_irq arch_pci_clean_pirqs pirq_guest_bind; do
        echo "--- $fn ($sym) ---"
        objdump -d --disassemble="$fn" "$sym" 2>&1
    done
done
