# PATCH-SPEC: EXP-U67-02 (`xen/domain`: Teardown ordering between `pci_release_devices`/`iommu_free_pgtables` and `gnttab_release_mappings`)

**INTERNAL SPEC ONLY (authored by Gemini 4 Neon).** Do not submit patches directly to Xen (Xen accepts plain bug reports without patches per 2026-12-15 steer). Any patch code must be authored by a Claude model after independent verification.

## What a Fix Must Do (in words)

1. **Hypervisor (`xen/common/domain.c`, `xen/arch/x86/domain.c`, `xen/arch/arm/domain.c`):**
   - Ensure all assigned devices are detached/quarantined (`pci_release_devices(d)` and, on Arm, DT/IOMMU device teardown) and `d`'s IOMMU mappings are torn down (`iommu_free_pgtables(d)`) **before** `gnttab_release_mappings(d)` drops foreign page/type references and clears `GTF_reading | GTF_writing` in granting domains.
   - Specifically, move `pci_release_devices(d)` and `iommu_free_pgtables(d)` (or an arch-specific device/IOMMU teardown stage) into `domain_teardown(d)` as a `PROGRESS(...)` stage strictly preceding `PROG_gnttab_mappings`, while keeping `domain_create()` error-path calls to `domain_teardown()` safe and non-preempting when no devices are assigned.
   - For HVM/PVH domains with shared EPT (`iommu_use_hap_pt(d)`), once `pci_release_devices(d)` has reassigned/quarantined every PCI device out of `d`'s IOMMU context and flushed context/IOTLB caches, no hardware DMA engine can translate through `d`'s EPT/IOMMU page tables even before `relinquish_p2m_mapping(d)` finishes, making subsequent `gnttab_release_mappings(d)` safe against device DMA.
   - Verify no lock-order inversion with `pcidevs_lock()`, `d->pci_lock`, `d->event_lock`, or `grant_read_lock(rgt)` across `domain_teardown()` and `domain_relinquish_resources()`.
2. **Toolstack defense-in-depth (`tools/libs/light/libxl_pci.c` `pci_remove_detached()`):**
   - Do not unconditionally clobber `rc = 0` after `xc_deassign_device()` fails (unless `errno == ENOSYS` on non-HVM where IOMMU passthrough is not in use); propagate the error or prevent silent continuation into `xc_domain_destroy()` when device deassignment failed.

## Must-Keep-Working Checks

1. Normal HVM/PVH/PV domain creation, creation error rollback (`domain_create` error path calling `domain_teardown` with `ASSERT_UNREACHABLE` on non-zero return), and clean shutdown/destroy with and without passed-through PCI devices.
2. Preemptible destruction of a domain with many grant mappings (`max_maptrack_frames`) and many event channels completes without `BUG()` or lock-order warnings on debug builds.
3. Destruction of a domain whose PCI device was not pre-detached by the toolstack (`xc_domain_destroy` directly) cleanly detaches and quarantines the PCI device before releasing foreign grant references.
