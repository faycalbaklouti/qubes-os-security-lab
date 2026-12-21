# Class changes for X44-0276

No functions moved to another class (0 class changes).

## Verification of D0 classification

- `xen/arch/x86/efi/runtime.h:12-21` `efi_update_l4_pgtable` — stays `D0`.
  - Sole call site: `xen/arch/x86/mm.c:5273` inside `virt_to_xen_l3e(unsigned long v)`, guarded by `!(l4e_get_flags(idle_pg_table[l4_table_offset(v)]) & _PAGE_PRESENT)` (`mm.c:5258,5268`).
  - Guest-reachable paths through `map_pages_to_xen()` or `xen_map_to_mfn()` (`vmap`, `__vmap`, `vmalloc`, `vzalloc`, `ioremap`, `vunmap`, `vmap_to_mfn`, e.g., `hvmemul_map_linear_addr`, `vpci/msix.c:get_table`, `subpage_mmio_map_page`) operate strictly inside `VMAP_VIRT_START..VMAP_VIRT_END` (PML4 slot 261). `idle_pg_table[261]` (`l4_table_offset(XEN_VIRT_START)`) is statically initialized with `_PAGE_PRESENT` in `xen/arch/x86/boot/x86_64.S:205-206` and never cleared, so guest-reachable calls never enter the branch that calls `efi_update_l4_pgtable()`.
  - After `efi_init_memory()` sets `efi_l4_mfn` (`xen/arch/x86/setup.c:2102` -> `mm.c:339` -> `common/efi/boot.c:1996`, after `paging_init()` and `zap_low_mappings()`), the only post-boot paths that can populate a previously non-present `idle_pg_table[]` L4 slot are:
    1. `do_platform_op(XENPF_mem_hotadd)` (`xen/arch/x86/platform_hypercall.c:790`) -> `memory_add()` (`xen/arch/x86/x86_64/mm.c:1206`) -> `map_pages_to_xen()` (directmap slots 262..510), gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`platform_hypercall.c:254`).
    2. `do_physdev_op(PHYSDEVOP_pci_mmcfg_reserved)` (`xen/arch/x86/physdev.c:527`) -> `pci_mmcfg_reserved()` -> `pci_mmcfg_arch_enable()` -> `mcfg_ioremap()` (`xen/arch/x86/x86_64/mmconfig_64.c:127`, PCI MCFG slot 257), gated by `xsm_resource_setup_misc(XSM_PRIV)` (`physdev.c:530`) and `is_hardware_domain(currd)` for HVM (`xen/arch/x86/hvm/hypercall.c:86-93`).
  - Under Qubes OS defaults (`CONFIG_XSM` disabled, dummy policy in `xen/include/xsm/dummy.h:420-424,606-610`), `XSM_PRIV` permits only dom0.
