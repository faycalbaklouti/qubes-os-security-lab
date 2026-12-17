# EXP-U67-02: domain teardown releases foreign grant references before it detaches passed-through devices

Verdict of the verifier lane EXP-U67-ver (Claude Opus 5.5): downgraded from a `sec:low` candidate to `bug:low`, hardening without a demonstrated security impact. Tracker note only: no issue, PR or mail, because non-security submissions are stopped (user decision, 14 Dec).

## What holds

Read on the R4.3 tree (RELEASE-4.19.6 plus the 84 `release4.3` patches), `stable-4.22` 59e7e3917930 and `staging` bc0508cfb96d. `domain_kill()` runs `domain_teardown()` first, and its first step, `gnttab_release_mappings()`, drops the references that the dying domain holds on pages other domains granted to it and clears their `GTF_reading` and `GTF_writing` bits. `pci_release_devices()` and `iommu_free_pgtables()` run later, in `domain_relinquish_resources()`. In between, a device that is still assigned to the dying domain keeps DMA access to those pages: through the shared EPT or the synced IOMMU tables for HVM and PVH, and through the IOMMU entries that the grant map added for PV.

## Why it isn't a security issue as reported

- The window needs a device that is still assigned when `XEN_DOMCTL_destroydomain` runs. libxl, which Qubes OS uses through libvirt, deassigns every PCI device first (`libxl__destroy_domid()` calls `libxl__device_pci_destroy_all()`), and `destroy_domid_pci_done()` stops the destroy when PCI removal reports an error.
- The one gap is in `pci_remove_detached()`: it logs a failed `xc_deassign_device()` and still reports success (`rc = 0`, `libxl_pci.c:2352` in the R4.3 tree, the same in `staging`). But `deassign_device()` in Xen fails only when the IOMMU is off, the device isn't found, the quarantine set-up runs out of memory or the IOMMU driver returns an error. None of these is under a guest's control in a default install: ATS is off by default, and a VT-d queued-invalidation timeout panics instead of returning an error.
- Under the Xen threat model the toolstack is trusted. A toolstack that destroys a domain while it still has a device assigned is outside that model.

## Corrections to the finder's report

- XSA-380 (b1ee10be5625) didn't create this order. Xen 4.14 already released grant mappings before `domain_relinquish_resources()`, and the order dates from d884b10778 (2006), before Xen had PCI passthrough. XSA-380 only made the release preemptible and moved it into `domain_teardown()`.

## What a hardening change would do (not written, not sent)

Release the grant mappings after `pci_release_devices()`, or remove their IOMMU entries first. Separately, `pci_remove_detached()` could pass a failed deassign up, so that libxl stops the destroy.

## Evidence

Source extracts with line numbers: `logs/04-directmap-teardown-libxl.log`, `logs/05-directmap-tail-libxl-destroy.log` and `logs/06-deassign-failures-and-dup-search.log` in the EXP-U67-ver lane directory. No live run: the verdict rests on the absence of an attacker-controlled path, which a run can't show.

Models used: finding by Gemini 4 Neon and Gemini 4 Carbon, verification by Claude Opus 5.5.
