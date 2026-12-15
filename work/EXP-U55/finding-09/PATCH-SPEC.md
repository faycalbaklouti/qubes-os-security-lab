# Internal Patch Specification: EXP-U39-09 (`x86/vmsi` + `passthrough/pci`: drop stale `msixtbl_entry` on deassign and verify `pdev->domain`)

**Note for upstream Xen Project:** Per Stefano Stabellini's guidance on `xen-devel` (2026-12-15), we send **bug reports without patches** to Xen Project lists (`xen-devel`, `security@xenproject.org`). This internal specification documents the exact fix requirements for our tracker / any Fable 5.2 writer if a local or downstream patch is later requested.

## Owner & State
- **Owner of PCI device assignment/deassignment:** `xen/drivers/passthrough/pci.c` (`deassign_device()`, `pci_remove_device()`), serialized by `pcidevs_lock()`.
- **Owner of `d->arch.hvm.msixtbl_list`:** `xen/arch/x86/hvm/vmsi.c` (`add_msixtbl_entry()`, `del_msixtbl_entry()`, `msixtbl_pt_register()`, `msixtbl_pt_unregister()`, `msixtbl_pt_cleanup()`), serialized for writers by `write_lock(&d->event_lock)` and read lock-free under `rcu_read_lock(&msixtbl_rcu_lock)` by `msixtbl_find_entry()`.
- **Lock ordering:** `pcidevs_lock()` -> `write_lock(&d->event_lock)` matches existing `free_domain_pirqs()` (`xen/arch/x86/irq.c:2500-2501`) and `pci_release_devices()` -> `arch_pci_clean_pirqs()` (`xen/drivers/passthrough/pci.c:974-976`).

## Required Changes (3 files, verified on Xen 4.19.6-7, 4.22.0, and staging `e1b61f9f54f7`)
1. `xen/arch/x86/hvm/vmsi.c`:
   - In `msixtbl_find_entry()` (line 187-199 across all three trees):
     - Switch `list_for_each_entry( entry, &d->arch.hvm.msixtbl_list, list )` to `list_for_each_entry_rcu( entry, &d->arch.hvm.msixtbl_list, list )`.
     - Verify ownership before returning `entry`: `entry->pdev && ACCESS_ONCE(entry->pdev->domain) == d`.
   - Add `void msixtbl_pt_cleanup_pdev(struct domain *d, const struct pci_dev *pdev)` right after `msixtbl_pt_cleanup()`:
     - If `!msixtbl_initialised(d)`, return.
     - Under `write_lock(&d->event_lock)`, walk `&d->arch.hvm.msixtbl_list` with `list_for_each_entry_safe()` and call `del_msixtbl_entry(entry)` whenever `entry->pdev == pdev`.
2. `xen/include/xen/pci.h`:
   - Declare `void msixtbl_pt_cleanup_pdev(struct domain *d, const struct pci_dev *pdev);` under `#ifdef CONFIG_HVM`, with an empty `static inline` stub under `#else`.
3. `xen/drivers/passthrough/pci.c`:
   - In `deassign_device()` (4.19: line 904; 4.22/staging: line 894): call `msixtbl_pt_cleanup_pdev(d, pdev);`.
     - **Maintainer-view refinement over prototype patch 0010:** place `msixtbl_pt_cleanup_pdev(d, pdev)` after `iommu_call(hd->platform_ops, reassign_device, d, target, devfn, pci_to_dev(pdev))` succeeds (so a failed `reassign_device` does not discard the entry while `d` still owns `pdev`), and also call `msixtbl_pt_cleanup_pdev(pdev->domain, pdev)` in `pci_remove_device()` (`pci.c:885-895`) before `free_pdev(pseg, pdev)` (plus `rcu_barrier()` or deferring `free_pdev` via RCU) so physical PCI hot-removal cannot leave a dangling `entry->pdev` pointer in `d->arch.hvm.msixtbl_list`.
     - Note: our nested-lab verification in EXP-U55 tested prototype patch `0010` directly as built on 4.19.6-7.

## Upstream `Fixes:` Commit (verified in `xen.git`)
- `Fixes: 34097f0d3080 ("hvm: passthrough MSI-X mask bit acceleration")`

## Must-Keep-Working List
- Normal Linux HVM `e1000e` passthrough with 3 MSI-X vectors and 0% packet loss.
- Repeated HVM create/destroy (`sys-net` restart) and assign/deassign cycles.
- Live PCI force-detach (`xl pci-detach -f`) from running HVM A followed by assignment to HVM B leaves Guest B's MSI-X mask state and live networking unaffected by Guest A's stale MMIO accesses.
