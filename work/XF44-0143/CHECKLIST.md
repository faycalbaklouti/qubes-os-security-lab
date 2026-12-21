# Bug-Class Checklist — X44-0143

Chunk: `X44-0143` (`r44`, class `G`, 227 lines, 7 functions)
Files: `xen/arch/x86/include/asm/iommu.h:1-148`, `xen/arch/x86/include/asm/pci.h:1-79`

## a. Sizes, counts, and indices from a guest
- Checked `IOMMU_PAGE_SHIFT` (`12`), `IOMMU_PAGE_SIZE` (`1 << 12`), and `IOMMU_PAGE_MASK` (`~(IOMMU_PAGE_SIZE - 1)`) at `xen/arch/x86/include/asm/iommu.h:22-24`. `IOMMU_PAGE_SIZE` and `IOMMU_PAGE_MASK` have signed `int` type (`IOMMU_PAGE_MASK` sign-extends to `0xfffffffffffff000ULL` on 64-bit promotion) and have no other references across `r44/xen/`.
- Checked `daddr_t`, `__dfn_to_daddr(dfn)`, `__daddr_to_dfn(daddr)`, `dfn_to_daddr(dfn)`, and `daddr_to_dfn(daddr)` at `xen/arch/x86/include/asm/iommu.h:26-32`, plus all callers (`xen/drivers/passthrough/vtd/iommu.c:769,2107,2116,2148,2161,2166,2195,2288`, `xen/drivers/passthrough/amd/iommu_cmd.c:364`, `xen/drivers/passthrough/amd/iommu_init.c:574`). VT-d `addr_to_dma_page_maddr()` (`vtd/iommu.c:328`) masks `addr` to `agaw_to_width(hd->arch.vtd.agaw)`, guest GFNs/DFNs are bounded by `paddr_bits` before reaching IOMMU map/unmap/flush, and `daddr_to_dfn` is only passed `uint64_t` hardware fault addresses (`amd/iommu_init.c:574`).
- Checked `iommu_sync_cache(const void *addr, unsigned int size)` at `xen/arch/x86/include/asm/iommu.h:121-125` and all 17 call sites (`p2m-ept.c:64,289,351`, `vtd/iommu.c:267,300,402,412,1625,1893,2138,2168,2235,2252`, `vtd/intremap.c:222,388,604`, `x86/iommu.c:662`). Every site passes a Xen-internal page-table or hardware-entry mapping and a compile-time constant `size <= PAGE_SIZE`.
- Checked `struct g2m_ioport` (`unsigned int gport, mport, np`) at `xen/arch/x86/include/asm/iommu.h:15-20` and its users (`xen/arch/x86/hvm/io.c:155-246`, `xen/arch/x86/domctl.c:727-774`), populated only by dom0 via `XEN_DOMCTL_ioport_mapping`.
- Checked `CF8_BDF`, `CF8_ADDR_LO`, `CF8_ADDR_HI`, and `CF8_ENABLED` at `xen/arch/x86/include/asm/pci.h:6-9` and all call sites (`xen/arch/x86/hvm/ioreq.c:277-298`, `xen/arch/x86/hvm/io.c:271-343`, `xen/arch/x86/pv/emul-priv-op.c:236-258`). All four macros use unsigned constants (`0x00ffff00U`, `0x000000fcU`, `0x0f000000U`, `0x80000000U`) yielding bounded unsigned bitfields (`BDF` in `0..0xffff`, `ADDR_LO` in `0..0xfc`, `ADDR_HI` in `0..0xf00`, `ENABLED` in `0..1`).
- Checked the remaining six inline functions (`iommu_get_ops`, `iommu_adjust_irq_affinities`, `iommu_supports_x2apic`, `iommu_disable_x2apic`, `is_pci_passthrough_enabled`, `arch_pci_device_physdevop`): all take `void` with no guest-supplied sizes, counts, or indices.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all 7 functions and all macros in `xen/arch/x86/include/asm/iommu.h:1-148` and `xen/arch/x86/include/asm/pci.h:1-79`: none index an array or perform a table lookup using guest-controlled values.
- Leads: none.

## c. Guest memory double fetch and guest handle checks
- Checked all 7 functions and all macros in `xen/arch/x86/include/asm/iommu.h:1-148` and `xen/arch/x86/include/asm/pci.h:1-79`: none access guest memory or invoke `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`.
- Checked guest-reachable caller entry points (`xen/common/memory.c:2002-2017` for `XENMEM_reserved_device_memory_map`, `xen/drivers/pci/physdev.c:26,46,64,81` for `pci_physdev_op`): guest-copied structs do not pass values into `iommu_get_ops()`, `is_pci_passthrough_enabled()`, or `arch_pci_device_physdevop()`.
- Leads: none.

## d. Locking, RCU, races with vCPU or domain teardown, and use after free
- Checked `iommu_get_ops()` (`xen/arch/x86/include/asm/iommu.h:72-76`): returns `&iommu_ops`, populated during boot (`xen/drivers/passthrough/x86/iommu.c:106,156`) and read-only afterward.
- Checked `iommu_supports_x2apic()` (`xen/arch/x86/include/asm/iommu.h:97-102`) for post-init use-after-free of `__initdata iommu_init_ops` (`x86/iommu.c:33`) and `__initconstrel` `intel_iommu_init_ops` / `_iommu_init_ops`. Checked both callers: `x2apic_bsp_setup()` (`xen/arch/x86/apic.c:787`) is `__init`, and `iommu_enable_x2apic()` (`x86/iommu.c:151-153`) gates the call on `system_state < SYS_STATE_active`. Verified `enum system_state` (`xen/include/xen/kernel.h:71-78`): `SYS_STATE_suspend` and `SYS_STATE_resume` are ordered after `SYS_STATE_active`, so S3 resume via `resume_x2apic()` (`apic.c:444`) skips the `__initdata` branch.
- Checked `iommu_adjust_irq_affinities()` (`asm/iommu.h:91-95`) and `iommu_disable_x2apic()` (`asm/iommu.h:106-110`): called only at boot (`x86/iommu.c:787`) or during ACPI sleep/resume under `pm_lock` (`xen/arch/x86/acpi/power.c:215,310`).
- Checked `iommu_sync_cache()` (`asm/iommu.h:121-125`): reads `__read_mostly iommu_non_coherent` (set during boot in `vtd/iommu.c:1343`) and calls `cache_writeback(addr, size)` (`xen/arch/x86/flushtlb.c:298-317`, issuing `clwb` + `sfence` or falling back to `cache_flush` at `flushtlb.c:268-296` with `clflush`/`clflushopt` + `sfence`/`mfence`); callers hold `hd->arch.mapping_lock`, p2m lock, or interrupt-remapping locks while target page tables remain mapped.
- Checked `struct arch_iommu` (`asm/iommu.h:34-57`) locks (`mapping_lock`, `pgtables.lock`) and `struct arch_pci_dev` (`asm/pci.h:18-37`) quarantine fields (`vtd.pgd_maddr`, `amd.root_table`, `pseudo_domid`, `leaf_mfn`, `pgtables_list`) across `vtd/iommu.c`, `amd/iommu_map.c`, `amd/pci_amd_iommu.c`, `x86/iommu.c`, and `passthrough/pci.c`: all mutations occur under `pcidevs_lock()`, matching the comment at `asm/pci.h:20-24`.
- Leads: none.

## e. Reference counts
- Checked all 7 functions and macros in `xen/arch/x86/include/asm/iommu.h:1-148` and `xen/arch/x86/include/asm/pci.h:1-79`: none acquire, release, or adjust page, domain, RCU, or grant reference counts.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all 7 functions in `xen/arch/x86/include/asm/iommu.h:1-148` and `xen/arch/x86/include/asm/pci.h:1-79`: none perform multi-step state updates (`iommu_get_ops`, `is_pci_passthrough_enabled`, and `arch_pci_device_physdevop` return constants/addresses; `iommu_supports_x2apic`, `iommu_adjust_irq_affinities`, `iommu_disable_x2apic`, and `iommu_sync_cache` perform a single delegated call).
- Leads: none.

## g. Hypercall continuations and preemption
- Checked all 7 functions in `xen/arch/x86/include/asm/iommu.h:1-148` and `xen/arch/x86/include/asm/pci.h:1-79`: none implement hypercall continuations or guest-bounded loops. `iommu_sync_cache()` (`asm/iommu.h:121-125`) loops over cache lines inside `cache_writeback()`/`cache_flush()` with compile-time constant `size <= PAGE_SIZE` across all 17 call sites.
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()`
- Checked `BUG_ON(!iommu_ops.init)` in `iommu_get_ops()` (`xen/arch/x86/include/asm/iommu.h:74`): `iommu_ops` is initialized from `*iommu_init_ops->ops` in `iommu_hardware_setup()` (`x86/iommu.c:106`) or `iommu_enable_x2apic()` (`x86/iommu.c:156`), and both Intel and AMD ops tables set non-NULL `.init`. All runtime/guest callers (`iommu_get_reserved_device_memory` at `iommu.c:682`, `iommu_domain_init` at `iommu.c:204`, `iommu_suspend/resume/crash_shutdown/quiesce`) check `iommu_enabled` or `is_iommu_enabled(d)`, which is only true after `iommu_hardware_setup()` succeeds (`iommu.c:571`).
- Checked `ASSERT((ops) == &iommu_ops)` in `iommu_call()` (`asm/iommu.h:63`) and `iommu_vcall()` (`asm/iommu.h:68`): in Qubes release builds (`CONFIG_DEBUG` is unset in `r44/xen/.config`), the `ASSERT` compiles out and `alternative_call`/`alternative_vcall` invokes `iommu_ops.fn` directly. Audited all 29 `iommu_call`/`iommu_vcall` call sites across `xen/drivers/passthrough/` and `xen/include/xen/iommu.h:518`: every runtime caller gates on `is_iommu_enabled(d)`, `hd->platform_ops != NULL`, `iommu_enabled`, `iommu_intremap`, or `iommu_quarantine` (whose `dom_io` initializes `platform_ops` at boot).
- Checked `xen/arch/x86/include/asm/pci.h:1-79`: contains no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked all 7 functions and all structs (`struct g2m_ioport`, `struct arch_iommu`, `struct iommu_init_ops`, `struct arch_pci_dev`) in `xen/arch/x86/include/asm/iommu.h:1-148` and `xen/arch/x86/include/asm/pci.h:1-79`: all structures are hypervisor-internal and none are copied to guest memory.
- Leads: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Checked Qubes `r44/xen/.config`: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32` unset, `CONFIG_SHADOW_PAGING` unset.
- Checked PV vs HVM/PVH path differences into `asm/pci.h`: `hvm_physdev_op()` (`xen/arch/x86/hvm/hypercall.c:87-93`) rejects non-hardware HVM/PVH domains with `-ENOSYS` for `PHYSDEVOP_pci_device_{add,remove,reset}`, whereas PV64 stub domains reach `pci_physdev_op()` via `do_physdev_op()` (`xen/arch/x86/physdev.c:655`) and hit `is_pci_passthrough_enabled()` (`xen/drivers/pci/physdev.c:22,60,77`) before `XSM_PRIV` rejection; `arch_pci_device_physdevop()` is short-circuited on x86. Neither function depends on compat layout or cross-vCPU state.
- Checked PV vs HVM/PVH paths into `asm/iommu.h`: `XENMEM_reserved_device_memory_map` reaches `iommu_get_ops()` from both native (`xen/common/memory.c:2010`) and compat (`xen/common/compat/memory.c:397`) handlers; `iommu_sync_cache()` behaves identically across HVM/PVH shared-EPT (`p2m-ept.c`) and VT-d (`vtd/iommu.c`) paths.
- Checked `CF8_*` macros (`asm/pci.h:6-9`): decoded identically across HVM (`hvm/ioreq.c:277-298`, `hvm/io.c:271-343`) and PV (`pv/emul-priv-op.c:236-258`, hardware-domain only).
- Leads: none.

## k. XSM checks
- Checked `asm/iommu.h` runtime callers: `iommu_adjust_irq_affinities()` and `iommu_disable_x2apic()` are reached only via `XENPF_enter_acpi_sleep`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254`. `iommu_supports_x2apic()` is boot-only. `iommu_get_ops()` is reached via `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:2010`), where `iommu_get_ops()` only returns `&iommu_ops` and exposes no privileged operation.
- Checked `asm/pci.h` callers: `is_pci_passthrough_enabled()` and `arch_pci_device_physdevop()` run in `pci_physdev_op()` (`xen/drivers/pci/physdev.c:22,60,77`) before `xsm_resource_plug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:683`), `xsm_resource_unplug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:840`), and `xsm_resource_setup_pci(XSM_PRIV, ...)` (`xen/drivers/pci/physdev.c:92`). Under Qubes default dummy XSM (`CONFIG_XSM` unset), `XSM_PRIV` rejects stub domains and driver domains on all three operations.
- Leads: none.

## l. Chunk XSA history
- `XSA-275` (`937ef32565fa`, `xen/include/asm-x86/iommu.h`): added `bool no_merge` to `struct arch_iommu` to suppress AMD IOMMU PTE merging after initial table creation; AMD PTE merging has since been replaced and the field no longer exists in `struct arch_iommu` (`asm/iommu.h:52-55`).
- `XSA-321` (`91526b460e50`, `xen/include/asm-x86/iommu.h`): introduced `iommu_sync_cache(addr, size)` for flushing shared EPT page-table writes on non-coherent VT-d. Checked the current implementation at `asm/iommu.h:121-125`, `iommu_non_coherent` setup at `vtd/iommu.c:1342-1343` (enabled globally if any DRHD lacks `ecap_coherent`), and fence ordering in `cache_writeback()`/`cache_flush()` (`flushtlb.c:268-317`); no missing flush or ordering omission exists in the helper.
- `XSA-378` (`c0e19d7c6c42`, `xen/include/asm-x86/iommu.h`): generalized `identity_maps` into common `struct arch_iommu` (`asm/iommu.h:42`) and declared `iommu_identity_mapping`/`iommu_identity_map_teardown` (`asm/iommu.h:112-115`); the field and declarations remain intact while implementation lives in `xen/drivers/passthrough/x86/iommu.c`.
- `XSA-400` (`14dd241aad8a`, `xen/arch/x86/include/asm/pci.h`): added per-device quarantine page-table fields (`vtd.pgd_maddr`, `amd.root_table`, `leaf_mfn`, `pgtables_list`, alongside `pseudo_domid`) to `struct arch_pci_dev` (`asm/pci.h:25-36`). Checked all references across `vtd/iommu.c`, `amd/iommu_map.c`, `amd/pci_amd_iommu.c`, `x86/iommu.c`, and `passthrough/pci.c`; initialization and teardown occur under `pcidevs_lock()`.
- Leads: none.
