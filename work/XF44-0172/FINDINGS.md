# Findings: X44-0172

No leads

## Why the bug-class pass found nothing

Chunk `X44-0172` consists solely of three core header files (`xen/include/xen/iommu.h:1-531`, `xen/include/xen/irq.h:1-212`, `xen/include/xen/pci.h:1-307`) containing 22 function definitions, type declarations, and preprocessor macros:

- 13 of the 22 functions are not compiled in the Qubes `r44` x86_64 configuration (`CONFIG_HAS_PASSTHROUGH=y`, `CONFIG_HAS_PCI=y`, `CONFIG_HVM=y`, `CONFIG_HAS_DEVICE_TREE_DISCOVERY` unset, `CONFIG_KEXEC` unset).
- 1 function (`clear_iommu_hap_pt_share`) is only called from `__init` boot setup (`hvm_enable`, `amd_iommu_init`, `vtd_setup`) before any guest exists.
- The remaining 8 compiled, guest- or device-reachable functions are small inline wrappers with no guest-memory accesses, no refcount operations, no loops/continuations, and no guest-controlled array indexing:
  - `_dfn`, `dfn_x`, `dfn_add`, `dfn_eq` (`iommu.h:32,42-50`): `uint64_t` typesafe boxing/unboxing, bounded addition, and equality comparison.
  - `iommu_update_ire_from_msi` (`iommu.h:514-519`): single-expression `iommu_intremap`-gated dispatcher whose return-value contract matches all 6 callers.
  - `get_irq_regs`, `set_irq_regs` (`irq.h:146-160`): per-CPU LIFO interrupt-frame accessors taking only Xen's own `cpu_user_regs` stack pointer.
  - `pcidevs_lock` (`pci.h:194-198`): `always_inline` recursive spinlock wrapper with `block_lock_speculation()` (XSA-453 hardening intact with zero callers bypassing via `pcidevs_lock_unsafe()`).
- All macros (`IOMMUF_order`, `dom_iommu`, `iommu_use_hap_pt`, `need_iommu_pt_sync`, `irq_to_desc`, `pirq_info`, `pirq_field`, `PCI_*`, `ECAM_REG_OFFSET`, `for_each_pdev`, `ASSERT_ALLOC_CONTEXT`, `ASSERT_PDEV_LIST_IS_READ_LOCKED`) and struct/union layouts (`pci_sbdf_t`, `struct pci_dev`, `struct domain_iommu`, `struct irq_desc`, `struct pirq`) were inspected across all 12 bug classes (a-l) and historical XSAs (`XSA-59`, `XSA-302`, `XSA-306`, `XSA-321`, `XSA-400`, `XSA-450`, `XSA-453`) with no guest-, stubdom-, or driver-domain-triggerable defect found in this chunk.

## Non-triggerable / out-of-chunk notes (not leads)

1. Latent `iommu_unmap()` -> `unmap_page()` parameter mismatch (`xen/include/xen/iommu.h:160,182-193,349-351` and out-of-chunk caller `xen/drivers/passthrough/iommu.c:424-425`): `struct iommu_ops::unmap_page` declares `unsigned int order`, and all backends (`amd_iommu_unmap_page`, `intel_iommu_unmap_page`, `arm_iommu_unmap_page`) use that parameter directly as `order`, whereas commit `c519819ff5c6` changed `iommu_unmap()` (`iommu.c:425`) to pass `flags | IOMMUF_order(order)`. If any caller ever passed `IOMMUF_preempt` (`1u << 8`) to `iommu_unmap()`, backends would receive `order >= 256`. Currently unreachable by any domain (including dom0) because zero callers in `r44` or upstream `dev-qubes` pass `IOMMUF_preempt` to `iommu_unmap()`.
2. Signed left-shift in `PCI_SBDF4_` / `PCI_SBDF2_` (`xen/include/xen/pci.h:35-39`): `(((s) & 0xffff) << 16)` promotes `uint16_t` `s` to signed 32-bit `int` and shifts into bit 31 when `s >= 0x8000` (C99/C11 UB). Harmless under GCC x86_64 code generation in Qubes release builds (`CONFIG_UBSAN` is unset) and immediately initializes `uint32_t .sbdf`.
