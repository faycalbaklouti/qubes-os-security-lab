# Class Check for X44-0312

No functions were moved to another class (`0` class changes). All 29 functions in `xen/drivers/vpci/rebar.c:1-176` (3 functions) and `xen/drivers/vpci/vpci.c:1-757` (26 functions) remain class `D0` (`assign_virtual_sbdf` is `not-built`).

## Verification of D0 classification

1. **Build configuration (`trees/r44/xen/.config`):**
   - `CONFIG_HAS_VPCI=y` (selected by `xen/arch/x86/Kconfig:35` when `CONFIG_HVM=y`).
   - `CONFIG_HAS_VPCI_GUEST_SUPPORT` is unset on x86 (selected only in `xen/arch/arm/Kconfig:12`). Consequently, `assign_virtual_sbdf()` (`vpci.c:28-66`) is not compiled (`not-built`), and `translate_virtual_device()` (`vpci.c:176-199`) compiles to an `ASSERT_UNREACHABLE(); return NULL;` stub.
   - `CONFIG_PV=y`, `CONFIG_XSM` is unset (dummy XSM policy in `xen/include/xsm/dummy.h`).

2. **`has_vpci(d)` is impossible for any untrusted domain on x86 and false for Qubes PV dom0:**
   - `has_vpci(d)` checks `d->arch.emulation_flags & X86_EMU_VPCI` (`xen/arch/x86/include/asm/domain.h:524`).
   - `d->arch.emulation_flags` is assigned solely in `arch_sanitise_domain_config()` (`xen/arch/x86/domain.c:873`) after `emulation_flags_ok()` (`xen/arch/x86/domain.c:753-811`).
   - `emulation_flags_ok()` allows `X86_EMU_VPCI` only for `CAP_HVM | CAP_HWDOM` (PVH dom0). PV domains (including PV dom0 and PV stub domains), PVH domUs (AppVMs), and HVM domUs (including driver domains such as `sys-net` and `sys-usb`) are rejected if `X86_EMU_VPCI` is set.
   - `opt_dom0_pvh` defaults to `!IS_ENABLED(CONFIG_PV)` (`xen/arch/x86/dom0_build.c:268`), which is `false` under Qubes defaults (PV dom0). Thus `has_vpci(d)` is `false` for every domain under Qubes defaults.

3. **Entry-point check for all external callers:**
   - Port I/O (`vpci_portio_read`/`write` -> `vpci_access_allowed`, `vpci_read`, `vpci_write`): `register_vpci_portio_handler()` (`xen/arch/x86/hvm/io.c:359-372`) returns immediately if `!has_vpci(d)`.
   - ECAM MMCFG (`vpci_mmcfg_read`/`write` -> `vpci_ecam_read`, `vpci_ecam_write`): `register_vpci_mmcfg_handler()` (`xen/arch/x86/hvm/io.c:492`) is called only from `pvh_setup_mmcfg()` (`xen/arch/x86/hvm/dom0_build.c:1323`, PVH dom0 boot) and `PHYSDEVOP_pci_mmcfg_reserved` (`xen/arch/x86/physdev.c:530,547`, gated by `xsm_resource_setup_misc(XSM_PRIV)` and `has_vpci(currd)`).
   - Extended capability re-init (`vpci_reinit_ext_capabilities` -> `vpci_remove_registers`, `cleanup_rebar`, `init_rebar`): called only from `PHYSDEVOP_pci_mmcfg_reserved` (`xen/arch/x86/physdev.c:530,542`, gated by `xsm_resource_setup_misc(XSM_PRIV)`) and returns early if `!pdev->vpci`.
   - PCI lifecycle (`vpci_assign_device`, `vpci_deassign_device`): called from dom0-only paths (`setup_one_hwdom_device` at boot; `pci_add_device` / `pci_remove_device` / `PHYSDEVOP_pci_device_reset` gated by `xsm_resource_{plug,unplug,setup}_pci(XSM_PRIV)`; `XEN_DOMCTL_{assign,deassign}_device` gated by `xsm_domctl(XSM_PRIV)` at `xen/common/domctl.c:550`). On driver-domain teardown (`domain_relinquish_resources` -> `pci_release_devices` -> `deassign_device`), `vpci_deassign_device()` returns immediately at `vpci.c:96` (`!has_vpci(pdev->domain) || !pdev->vpci`) and `vpci_assign_device()` returns immediately at `vpci.c:133` (`!has_vpci(pdev->domain)`) because neither the driver domain, `dom_io`, nor Qubes PV `hardware_domain` has `has_vpci` set. No attacker-controlled data is read or processed before those guards, so class `D0` holds.
