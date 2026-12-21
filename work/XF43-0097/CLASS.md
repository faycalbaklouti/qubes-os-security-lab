# Class check for chunk X43-0097 (`xen/include/xen/vpci.h:1-317`, tree `r43`)

0 class changes. Every function in `xen/include/xen/vpci.h:1-317` remains in class `D0` (5 built inline functions are PVH dom0 only and unreachable under Qubes OS 4.3 defaults; 6 `#else /* !CONFIG_HAS_VPCI */` stubs are `not-built`).

## Justification

1. **Build configuration (`trees/r43/xen/.config`):**
   - `CONFIG_HAS_VPCI=y` (selected by `xen/arch/x86/Kconfig:32: select HAS_VPCI if HVM`, with `CONFIG_HVM=y`).
   - `CONFIG_HAS_VPCI_GUEST_SUPPORT` is not set (nothing on x86 selects it).
   - Consequently, lines 275-305 (`#else /* !CONFIG_HAS_VPCI */`) containing `vpci_assign_device`, `vpci_deassign_device`, `vpci_dump_msi`, `vpci_read`, `vpci_write`, and `vpci_process_pending` are preprocessed out (`not-built`).

2. **Strict x86 `X86_EMU_VPCI` domain gate:**
   - The sole writer of `d->arch.emulation_flags` is `arch_domain_create()` (`xen/arch/x86/domain.c:819-838`), which enforces `emulation_flags_ok()` (`xen/arch/x86/domain.c:743-769`).
   - For PV domains (`!is_hvm_domain(d)`), only `0` or `X86_EMU_PIT` is allowed.
   - For non-hardware HVM/PVH domains (`is_hvm_domain(d) && !is_hardware_domain(d)`), only full HVM `(X86_EMU_ALL & ~(X86_EMU_VPCI | X86_EMU_USE_PIRQ))` (with optional `X86_EMU_USE_PIRQ`) or PVH `X86_EMU_LAPIC` is allowed. `X86_EMU_VPCI` (`1U << 10`) is rejected with `-EOPNOTSUPP`.
   - System domains (`dom_io`, `dom_xen`, `dom_cow`) have `emulation_flags == 0`.
   - `XEN_X86_EMU_VPCI` is set only in `create_dom0()` (`xen/arch/x86/setup.c:908-915`) when `opt_dom0_pvh` is true (`xen/arch/x86/dom0_build.c:267` defaults `opt_dom0_pvh = !IS_ENABLED(CONFIG_PV)`, which is `false` because `CONFIG_PV=y`, and Qubes OS 4.3 boots dom0 as PV).

3. **Caller gating for all 5 compiled inline functions:**
   - `vpci_add_register` (50-58): called only by `init_header` (`header.c`), `init_msi` (`msi.c`), and `init_msix` (`msix.c`), all invoked only via `vpci_assign_device()` (`xen/drivers/vpci/vpci.c:163`), which returns 0 at line 137 if `!has_vpci(pdev->domain)`.
   - `vmsix_table_base` (233-237), `vmsix_table_addr` (239-243), `vmsix_table_size` (250-256), `vmsix_entry_nr` (258-262): called only from vPCI BAR/MSI-X handlers (`modify_bars`, `vpci_make_msix_hole`, `update_entry`, `vpci_msix_arch_enable_entry`, and `vpci_msix_table_ops` callbacks in `xen/drivers/vpci/{header,msix}.c` and `xen/arch/x86/hvm/vmsi.c`), all registered exclusively by `vpci_assign_device()` when `has_vpci(pdev->domain)` is true.
   - All other vPCI entry points (`register_vpci_portio_handler` at `hvm/io.c:364`, `register_vpci_mmcfg_handler` at `hvm/dom0_build.c:1320` and `physdev.c:504,514`, `hvm_do_resume` at `hvm/hvm.c:516`, `vpci_dump_msi` at `msi.c:284`) are likewise gated on `has_vpci()` and/or dom0 privilege (`XSM_PRIV` / boot / debug key).
   - When PCI devices are assigned to or deassigned from driver domains (`assign_device` / `deassign_device` in `xen/drivers/passthrough/pci.c:960,1586`), `vpci_assign_device()` returns 0 immediately because `has_vpci()` is `false` for all domUs, `dom_io`, and Qubes PV dom0.
