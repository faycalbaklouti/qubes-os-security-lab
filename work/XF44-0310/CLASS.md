# Class Check - X44-0310

Zero class changes (`0` functions moved). Every function in chunk `X44-0310` (`xen/drivers/vpci/cap.c:1-421`, 9 functions; `xen/drivers/vpci/header.c:1-944`, 14 functions) remains `D0` (PVH hardware domain only, plus one boot-only `__init` helper `apply_map`). No untrusted domain under the Qubes OS threat model (PVH/HVM AppVM, PV64 stub domain, or HVM/PVH driver domain with PCI passthrough) can reach any function in this chunk.

## Reachability verification

1. **x86 domain emulation flags gate (`xen/arch/x86/domain.c:753-813, 850-873`):**
   `d->arch.emulation_flags` is assigned exclusively in `arch_domain_create()` (`xen/arch/x86/domain.c:873`) after `emulation_flags_ok(d, emflags)` (`domain.c:753-813`). On x86, `emulation_flags_ok()` permits `X86_EMU_VPCI` (`XEN_X86_EMU_VPCI`) only for `CAP_HVM | CAP_HWDOM` (PVH dom0, `domain.c:775-779`). It unconditionally rejects `X86_EMU_VPCI` (`-EOPNOTSUPP`) for:
   - PV dom0 and PV domU (`domain.c:767-770`: `.min = 0, .opt = X86_EMU_PIT`);
   - PVH domU (`domain.c:782-785`: `.min = X86_EMU_LAPIC, .opt = 0`);
   - HVM domU (`domain.c:788-794`: `.min = X86_EMU_ALL & ~(X86_EMU_VPCI | X86_EMU_USE_PIRQ), .opt = X86_EMU_USE_PIRQ`).
   In addition, `CONFIG_HAS_VPCI_GUEST_SUPPORT` is not enabled in the Qubes x86 build (`xen/.config` enables `CONFIG_HAS_VPCI=y` only), `tools/libs/light/libxl_x86.c:11` clears `XEN_X86_EMU_VPCI`, and `translate_virtual_device()` (`xen/drivers/vpci/vpci.c:176-199`) compiles to `ASSERT_UNREACHABLE(); return NULL;`.

2. **Qubes OS dom0 mode (`xen/arch/x86/setup.c:1055-1066`, `xen/arch/x86/dom0_build.c:268`):**
   `opt_dom0_pvh` defaults to `!IS_ENABLED(CONFIG_PV)` (`false` in the Qubes build) and Qubes OS runs a PV dom0. Consequently `has_vpci(d)` (`xen/arch/x86/include/asm/domain.h:524`) is `false` for every domain on a default Qubes OS host, including dom0.

3. **Entry-point check for every external symbol and callback in `cap.c` and `header.c`:**
   - `vpci_init_capabilities` (`cap.c:288`), `vpci_cleanup_capabilities` (`cap.c:361`), and `vpci_init_header` (`header.c:747`): called from `vpci_assign_device` (`vpci.c:158,162`) and `vpci_deassign_device` (`vpci.c:105`), which return immediately when `!has_vpci(pdev->domain)` (`vpci.c:96,133`), and from `vpci_reinit_ext_capabilities` (`cap.c:408,410`).
   - `vpci_reinit_ext_capabilities` (`cap.c:392`): called only from `physdev_check_pci_extcfg` (`xen/arch/x86/physdev.c:184`) <- `pci_segment_iterate` <- `do_physdev_op(PHYSDEVOP_pci_mmcfg_reserved)` (`xen/arch/x86/physdev.c:542`), gated by `xsm_resource_setup_misc(XSM_PRIV)` (`physdev.c:530`, dom0 only) and returning immediately when `!pdev->vpci` (`cap.c:394`).
   - `vpci_process_pending` (`header.c:177`): called only from `hvm_do_resume` (`xen/arch/x86/hvm/hvm.c:527`) under `if ( has_vpci(v->domain) && vpci_process_pending(v) )`.
   - Register callbacks registered by `vpci_init_header` (`cmd_write`, `guest_cmd_read`, `bar_write`, `guest_mem_bar_write`, `guest_mem_bar_read`, `rom_write`): dispatched only through `vpci_read`/`vpci_write` from `vpci_portio_{read,write}` (registered only when `has_vpci(d)` at `xen/arch/x86/hvm/io.c:363`) and `vpci_mmcfg_{read,write}` (registered only for PVH dom0 at `xen/arch/x86/hvm/dom0_build.c:1323` and `xen/arch/x86/physdev.c:547` under `XSM_PRIV` + `has_vpci(currd)`). The three `guest_*` callbacks (`guest_cmd_read`, `guest_mem_bar_write`, `guest_mem_bar_read`) are only registered when `!is_hardware_domain(pdev->domain)`, which is impossible on x86.
   - `apply_map` (`header.c:251`): marked `__init`, called only from `modify_bars` (`header.c:513`) when `system_state < SYS_STATE_active` during PVH dom0 construction (boot-only within the `D0` chunk).
   - All remaining functions (`vpci_get_previous_cap_register`, `vpci_capability_hide`, `vpci_get_previous_ext_cap_register`, `vpci_ext_capability_hide`, `vpci_init_capability_list`, `vpci_init_ext_capability_list`, `map_range`, `modify_decoding`, `defer_map`, `modify_bars`, `bar_add_rangeset`) are file-static helpers called exclusively from the entry points above.

4. **Note on `XSA-492` (`6bb83b1aa01b`):**
   `xsa-history.tsv` records `XSA-492` on `xen/drivers/vpci/header.c:71` (`map_range`), which split `.iomem_mapping()` into `xsm_iomem_mapping_vpci(XSM_HOOK, ...)` so `do_domctl()` could tighten its hook to `XSM_DM_PRIV` while vPCI kept `XSM_HOOK`. That change does not open any guest reachability into `header.c` on x86.
