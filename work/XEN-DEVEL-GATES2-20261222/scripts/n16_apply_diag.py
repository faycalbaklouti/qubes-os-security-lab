#!/usr/bin/env python3
"""Read-only diagnostic printk for N16 in xen/arch/x86/msi.c (zero logic changes)."""
import pathlib, sys

path = pathlib.Path("/usr/src/xen-4.22.0/xen/arch/x86/msi.c")
src = path.read_text()

if "N16_DIAG" in src:
    print("N16_DIAG already present")
    sys.exit(0)

target = """        msix->pba.first = PFN_DOWN(pba_paddr);
        msix->pba.last = PFN_DOWN(pba_paddr +
                                  BITS_TO_LONGS(msix->nr_entries) - 1);
        WARN_ON(rangeset_overlaps_range(mmio_ro_ranges, msix->pba.first,
                                        msix->pba.last));"""

replace = """        msix->pba.first = PFN_DOWN(pba_paddr);
        msix->pba.last = PFN_DOWN(pba_paddr +
                                  BITS_TO_LONGS(msix->nr_entries) - 1);
        {
            unsigned long expected_pba_last = PFN_DOWN(pba_paddr +
                BITS_TO_LONGS(msix->nr_entries) * sizeof(unsigned long) - 1);
            printk(XENLOG_INFO "N16_DIAG: dev=%pp nr_entries=%u pba_paddr=0x%"PRIx64" "
                   "BITS_TO_LONGS=%u actual_bytes=%zu table=[0x%lx,0x%lx] "
                   "buggy_pba=[0x%lx,0x%lx] expected_pba=[0x%lx,0x%lx] mismatch=%d\\n",
                   &dev->sbdf, msix->nr_entries, pba_paddr,
                   BITS_TO_LONGS(msix->nr_entries),
                   BITS_TO_LONGS(msix->nr_entries) * sizeof(unsigned long),
                   msix->table.first, msix->table.last,
                   msix->pba.first, msix->pba.last,
                   msix->pba.first, expected_pba_last,
                   msix->pba.last != expected_pba_last);
        }
        WARN_ON(rangeset_overlaps_range(mmio_ro_ranges, msix->pba.first,
                                        msix->pba.last));"""

assert src.count(target) == 1, "target not unique"
src = src.replace(target, replace, 1)

target2 = """        if ( rangeset_add_range(mmio_ro_ranges, msix->pba.first,
                                msix->pba.last) )
            WARN();"""

replace2 = """        if ( rangeset_add_range(mmio_ro_ranges, msix->pba.first,
                                msix->pba.last) )
            WARN();
        {
            unsigned int pba_off = pci_conf_read32(dev->sbdf, msix_pba_offset_reg(pos));
            paddr_t pba_base = ((paddr_t)msix->pba.first << PAGE_SHIFT) + PAGE_OFFSET(pba_off & ~PCI_MSIX_BIRMASK);
            unsigned long expected_pba_last = PFN_DOWN(pba_base +
                BITS_TO_LONGS(msix->nr_entries) * sizeof(unsigned long) - 1);
            printk(XENLOG_INFO "N16_DIAG: post-add dev=%pp in_mmio_ro(pba.first=0x%lx)=%d "
                   "in_mmio_ro(pba.last=0x%lx)=%d in_mmio_ro(expected_last=0x%lx)=%d\\n",
                   &dev->sbdf,
                   msix->pba.first, rangeset_contains_singleton(mmio_ro_ranges, msix->pba.first),
                   msix->pba.last, rangeset_contains_singleton(mmio_ro_ranges, msix->pba.last),
                   expected_pba_last, rangeset_contains_singleton(mmio_ro_ranges, expected_pba_last));
        }"""

assert src.count(target2) == 1, "target2 not unique"
src = src.replace(target2, replace2, 1)

path.write_text(src)
print("Successfully applied read-only N16_DIAG instrumentation to", path)
