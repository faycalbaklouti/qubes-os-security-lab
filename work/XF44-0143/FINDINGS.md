# Findings — X44-0143

No leads.

## Why the bug-class pass found nothing

Chunk `X44-0143` consists of two x86 architecture headers (`xen/arch/x86/include/asm/iommu.h:1-148` and `xen/arch/x86/include/asm/pci.h:1-79`) containing 7 short `static inline` helpers, macro definitions, and hypervisor-internal structure declarations:

1. **No guest-controlled data flows into any function in the chunk.** Six of the seven functions (`iommu_get_ops`, `iommu_adjust_irq_affinities`, `iommu_supports_x2apic`, `iommu_disable_x2apic`, `is_pci_passthrough_enabled`, `arch_pci_device_physdevop`) take `void`. The seventh (`iommu_sync_cache`) accepts `(const void *addr, unsigned int size)`, and all 17 call sites across `p2m-ept.c`, `vtd/iommu.c`, `vtd/intremap.c`, and `x86/iommu.c` pass Xen-mapped IOMMU/EPT structure pointers with compile-time constant sizes (`<= PAGE_SIZE`). None of the functions access guest memory, copy structures to a guest, index arrays, manipulate reference counts, or implement hypercall continuations.
2. **Four of the seven functions are not reachable by any attacker domain under Qubes defaults.** `iommu_supports_x2apic()` is strictly boot-only (`__init` `x2apic_bsp_setup()`, and `iommu_enable_x2apic()` guarded by `system_state < SYS_STATE_active`, which excludes `SYS_STATE_suspend` and `SYS_STATE_resume`). `iommu_adjust_irq_affinities()` and `iommu_disable_x2apic()` are invoked only at boot or during dom0-only ACPI S3 sleep/resume (`XENPF_enter_acpi_sleep`, gated by `xsm_platform_op(XSM_PRIV, ...)` at `xen/arch/x86/platform_hypercall.c:254`). `arch_pci_device_physdevop()` is short-circuited at compile time on x86 by `!is_pci_passthrough_enabled()` (constant `false`) at all three call sites in `xen/drivers/pci/physdev.c:22,60,77`.
3. **The three guest-reachable functions and the header macros have no reachable defect.**
   - `iommu_get_ops()` (`asm/iommu.h:72-76`) has `BUG_ON(!iommu_ops.init)`, but every runtime and guest caller (`iommu_get_reserved_device_memory` at `xen/drivers/passthrough/iommu.c:682`, `iommu_domain_init` at `iommu.c:204`, and host suspend/resume/quiesce) gates on `iommu_enabled` or `is_iommu_enabled(d)`, which is only true after `iommu_hardware_setup()` populates `iommu_ops` with non-NULL `.init`.
   - `iommu_sync_cache()` (`asm/iommu.h:121-125`) delegates to `cache_writeback()` (`xen/arch/x86/flushtlb.c:298-317`, `clwb` + `sfence`, falling back to `cache_flush()` with `clflush`/`clflushopt` + `sfence`/`mfence`) whenever `__read_mostly iommu_non_coherent` is set at boot (`vtd/iommu.c:1342-1343`, set if any VT-d unit lacks `ecap_coherent`).
   - `is_pci_passthrough_enabled()` (`asm/pci.h:55-58`) returns constant `true` on x86; all three `pci_physdev_op()` callers (`PHYSDEVOP_pci_device_{add,remove,reset}`) immediately enforce `XSM_PRIV` checks (`xsm_resource_plug_pci`, `xsm_resource_unplug_pci`, `xsm_resource_setup_pci`) before mutating PCI state, and HVM/PVH non-hardware domains are blocked earlier by `is_hardware_domain(currd)` in `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:91`).
   - Macros (`IOMMU_PAGE_*`, `__dfn_to_daddr`/`__daddr_to_dfn`, `iommu_call`/`iommu_vcall`, `CF8_*`) and XSA history sites (`XSA-275`, `XSA-321`, `XSA-378`, `XSA-400`) were checked across all callers in `r44`: `ASSERT((ops) == &iommu_ops)` in `iommu_call`/`iommu_vcall` is backed by runtime `is_iommu_enabled(d)`/`iommu_enabled`/`iommu_intremap`/`hd->platform_ops` checks at all 29 call sites; `CF8_*` masks use unsigned constants producing bounded fields; `struct arch_pci_dev` quarantine fields from `XSA-400` are mutated under `pcidevs_lock()`.

## Comparison with r43 and newest upstream

- `r43` vs `r44`: `xen/arch/x86/include/asm/iommu.h` is byte-identical between `r43` and `r44`. `xen/arch/x86/include/asm/pci.h` differs only by adding the forward declaration `struct pci_dev;`, the constant-true inline `arch_pci_device_physdevop()`, and the `void pci_setup(void);` declaration in `r44`.
- Newest upstream (`QubesOS/xen` `dev-qubes` on `aws`): commits since `RELEASE-4.22.0` (`f3a525c259` updating `pci_conf_write_intercept` prototype to `pci_sbdf_t`, `c292772b49` MMCFG setup order) contain no security fixes for either header.

## Check of `scope.tsv` reachability note

`scope.tsv` lists both headers as class `G` with the note:
`PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device`

Checked against `r44`:
- Class `G` is accurate for both files, but the reachability note is inaccurate in detail:
  - `xen/arch/x86/include/asm/iommu.h`: `iommu_get_ops()` is reachable by *any* unprivileged HVM, PVH, or PV guest (without PCI passthrough) via `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:2010`), while 3 of the 5 functions (`iommu_supports_x2apic`, `iommu_adjust_irq_affinities`, `iommu_disable_x2apic`) are boot or dom0 ACPI-S3 only and unreachable from any guest, stub domain, or driver domain.
  - `xen/arch/x86/include/asm/pci.h`: its two inline functions (`is_pci_passthrough_enabled`, `arch_pci_device_physdevop`) are only used in `xen/drivers/pci/physdev.c:22,60,77` (`PHYSDEVOP_pci_device_{add,remove,reset}`), not in DMA/pirq/MSI/EOI/MSI-X paths; HVM/PVH domains (including HVM/PVH driver domains) are rejected before reaching `pci_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:91`), leaving only PV64 stub domains able to reach `is_pci_passthrough_enabled()` (before `XSM_PRIV` rejects them), while `arch_pci_device_physdevop()` is short-circuited on x86. Meanwhile the `CF8_*` macros (`asm/pci.h:6-9`) are reached by *any* HVM/PVH qube accessing I/O ports `0xcf8`/`0xcfc` via `hvm/ioreq.c` and `hvm/io.c`.
