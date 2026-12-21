# Findings — X44-0290 (r44)

No leads.

## Why the bug-class pass found nothing

All 21 functions across `xen/arch/x86/x86_64/cpu_idle.c`, `xen/arch/x86/x86_64/cpufreq.c`, `xen/arch/x86/x86_64/mmconfig_64.c`, `xen/arch/x86/x86_64/pci.c`, and the 61-line compat macro wrapper `xen/arch/x86/x86_64/platform_hypercall.c` were audited in source order and across bug classes (a)–(l) against the Qubes OS threat model (HVM/PVH qubes, PV64 stub domains, and driver domains such as `sys-net` / `sys-usb` under Qubes defaults with `!CONFIG_XSM`, `!CONFIG_PV32`, `CONFIG_COMPAT=y`, `!CONFIG_DEBUG`).

1. **Compat platform hypercall path (`x86_64/platform_hypercall.c`, `x86_64/cpu_idle.c`, `x86_64/cpufreq.c`):**
   - An HVM or PVH guest in 32-bit/16-bit/real mode reaches `compat_platform_op` (`xen/include/hypercall-defs.c:239`, `xen/arch/x86/hvm/hypercall.c:174-176`) via `x86_64/platform_hypercall.c:51` -> `../platform_hypercall.c:242-256`.
   - Before the XSM gate, it performs only one checked `copy_from_guest(op, u_xenpf_op, 1)` into stack buffer `curop` (`u_xenpf_op` is zero-extended 32-bit, so `is_compat_arg_xlat_range` in `copy_from_user_hvm` cannot match `PERDOMAIN_ALT_VIRT_START = PML4_ADDR(4)`) and compares `op->interface_version != XENPF_INTERFACE_VERSION` (returning `-EACCES` with no copy-out or lock acquisition).
   - `xsm_platform_op(XSM_PRIV, op->cmd)` at `xen/arch/x86/platform_hypercall.c:254` calls `is_control_domain(current->domain)` (`xen/include/xen/sched.h:1169`, guarded by `evaluate_nospec(d->is_privileged)`) and returns `-EPERM` for every non-dom0 domain.
   - Consequently, `xlat_malloc`, `copy_from_compat_state`, `compat_set_cx_pminfo`, `compat_set_px_pminfo`, and `compat_set_cppc_pminfo` are completely unreachable by untrusted domains (and unused by 64-bit PV dom0).

2. **MMCONFIG and x86_64 PCI config accessors (`x86_64/mmconfig_64.c`, `x86_64/pci.c`):**
   - `mcfg_ioremap`, `pci_mmcfg_arch_enable`, `pci_mmcfg_arch_disable` are boot-only or behind `PHYSDEVOP_pci_mmcfg_reserved` (`xsm_resource_setup_misc(XSM_PRIV)` at `xen/arch/x86/physdev.c:530`).
   - `pci_mmcfg_arch_init` is `__init` (boot-only).
   - `pci_ro_mmcfg_decode` is called only from `pv_ro_page_fault` behind `is_hardware_domain(currd)` (`xen/arch/x86/pv/ro-page-fault.c:439`); `pci_mmcfg_decode`'s only other caller (`xen/arch/x86/mm.c:935`) is compiled out under `#ifndef NDEBUG` in Qubes's `!CONFIG_DEBUG` build.
   - `pci_conf_write8` is called only from boot/reboot/debug-port code and hwdom-only vPCI handlers (`XEN_X86_EMU_VPCI` is cleared for domUs in `tools/libs/light/libxl_x86.c:11`).
   - The 9 guest/stubdom/driver-domain reachable functions (`get_virt`, `pci_dev_base`, `pci_mmcfg_read`, `pci_mmcfg_write`, `pci_conf_read8`, `pci_conf_read16`, `pci_conf_read32`, `pci_conf_write16`, `pci_conf_write32`) are reached via stubdom `PHYSDEVOP_map_pirq`/`unmap_pirq` (`XSM_DM_PRIV` + `irq_access_permitted` + `pci_get_pdev(d, msi->sbdf)`) and HVM driver-domain `msixtbl_write`/EOI (`xen/arch/x86/msi.c`). Every reachable caller supplies an assigned device's `pdev->sbdf`, a fixed aligned register offset well within `[0, 4096 - len]`, and `len` in `{1, 2, 4}`. Address arithmetic across `mcfg_ioremap`, `get_virt`, and `pci_dev_base` stays within mapped MCFG pages, and CF8/CFC fallback calls satisfy `pci_conf_read`/`pci_conf_write`'s `BUG_ON((offset + bytes) > 4)`.

## `scope.tsv` reachability corrections

- `xen/arch/x86/x86_64/platform_hypercall.c` (`G`): **Accurate.** HVM32/PVH32 guests reach `copy_from_guest` and the `interface_version` check before `xsm_platform_op(XSM_PRIV)`.
- `xen/arch/x86/x86_64/cpu_idle.c` (`D0`): **Accurate.** All 3 functions sit behind `xsm_platform_op(XSM_PRIV)`.
- `xen/arch/x86/x86_64/cpufreq.c` (`D0`): **Accurate.** Both functions sit behind `xsm_platform_op(XSM_PRIV)`.
- `xen/arch/x86/x86_64/mmconfig_64.c` (`D0` in `scope.tsv`): **Wrong — should be `G`.** `get_virt`, `pci_dev_base`, `pci_mmcfg_read`, and `pci_mmcfg_write` are reachable by PV64 stub domains (`PHYSDEVOP_map_pirq`/`unmap_pirq` -> `msi.c` -> `x86_64/pci.c`) and HVM driver domains (`sys-net`, `sys-usb`, via `msixtbl_write`/EOI -> `msi.c` -> `x86_64/pci.c`) whenever `sbdf.seg != 0` or `reg > 255`.
- `xen/arch/x86/x86_64/pci.c` (`D0` in `scope.tsv`): **Wrong — should be `G`.** `pci_conf_read8`, `pci_conf_read16`, `pci_conf_read32`, `pci_conf_write16`, and `pci_conf_write32` are reachable by PV64 stub domains and HVM driver domains (`sys-net`, `sys-usb`) through the MSI/MSI-X paths in `xen/arch/x86/msi.c` and `xen/drivers/pci/pci.c`.

## Non-security / dom0-only / defense-in-depth observations (not leads)

- `xen/arch/x86/x86_64/mmconfig_64.c:58-114` (`pci_mmcfg_read`, `pci_mmcfg_write`): `int reg` is signed and lines 64/94 check only `(reg > 4095)`, omitting `reg < 0`, `reg + len > 4096`, and a `default:` branch on `switch (len)`. Not a security lead because no guest-reachable caller can pass negative `reg`, `reg + len > 4096`, or `len` outside `{1, 2, 4}`.
- `xen/arch/x86/x86_64/cpu_idle.c:40` (`xlat_malloc`): `(size + 0x3fUL) & ~0x3fUL` wraps to `0` if `size > SIZE_MAX - 0x3fUL`, bypassing the `xlat_page_left_size` check. Unreachable by non-dom0 (`XSM_PRIV`), and all current callers pass `1` or a `uint32_t` count (`sizeof(xen_processor_cx_t) * UINT32_MAX << SIZE_MAX`).
- `xen/arch/x86/x86_64/mmconfig_64.c:164-180` (`pci_mmcfg_arch_disable`): clears `pci_mmcfg_virt[idx].virt = NULL` and unmaps the VA range without synchronizing concurrent lockless `pci_mmcfg_read`/`pci_mmcfg_write` readers and without removing `mmio_ro_ranges` entries. Only dom0 (trusted) can call `PHYSDEVOP_pci_mmcfg_reserved`.

## r43 comparison

Compared all 5 files against `/srv/lanes/xenwave/trees/r43/`: `cpu_idle.c` and `pci.c` are identical; `cpufreq.c` and `platform_hypercall.c` add `compat_set_cppc_pminfo` in r44 (dom0-only behind `XSM_PRIV`); `mmconfig_64.c` only adjusts return codes of `pci_mmcfg_arch_enable` and `pci_mmcfg_arch_disable` (dom0-only). No differences introduce guest-triggerable defects.
