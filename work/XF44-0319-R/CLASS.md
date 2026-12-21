# Class Check - Chunk X44-0319 (Redo: XF44-0319-R)

**Class changes:** 0 (all 14 functions remain `BOOT`; no function moved to `G` or `D0`).

## Threat-Model Reachability Verification

Under the Qubes OS threat model, the attacker controls an HVM or PVH qube, a compromised PV64 stub domain, or a driver domain with PCI passthrough; dom0, the toolstack, the bootloader, and firmware are trusted.

1. **`xen/arch/x86/boot/reloc.c` (8 functions):**
   - Single external entry point: `reloc()` is called once from `xen/arch/x86/boot/head.S:517` (`trampoline_setup`) in 32-bit unpaged early boot before `__start_xen()`, dom0, or any guest exists.
   - `reloc.c` is compiled into `built-in-32.o` (`xen/arch/x86/boot/Makefile:6`) and placed in `.init.text` (`xen/tools/combine_two_binaries.py:37`), which is reclaimed after boot.
   - `pvh_info_reloc()` is additionally dead-code-eliminated in Qubes (`IS_ENABLED(CONFIG_PVH_GUEST)` is `0` because `CONFIG_XEN_GUEST` is not set in `r44/xen/.config`).
   - No guest, stub domain, or driver domain can invoke any function in `reloc.c` or supply any input to it. All 8 functions remain `BOOT`.

2. **`xen/arch/x86/boot/trampoline.S` (6 symbols):**
   - `trampoline_boot_cpu_entry` runs once on the BSP during early boot (`head.S:701,711`) before paging or dom0 exists; `trampoline_perm_end` is a non-executable link-time boundary label (`xen.lds.S:433`).
   - `entry_SIPI16` (aliased by `trampoline_start` at `head.S:713`), `trampoline_protmode_entry`, and `start64` run during BSP/AP boot and can also execute post-boot during AP bringup (`do_boot_cpu()` at `xen/arch/x86/smpboot.c:570` <- `__cpu_up()` <- `cpu_up()`). Every post-boot caller of `cpu_up()` is strictly dom0-privileged (`XSM_PRIV`):
     - `XENPF_cpu_online` / `XENPF_core_parking` (`xen/arch/x86/platform_hypercall.c:752,806`, gated by `xsm_platform_op(XSM_PRIV, ...)` at `platform_hypercall.c:254`);
     - `XEN_SYSCTL_set_cpu_smt` / CPU hotplug (`xen/arch/x86/sysctl.c:67,126`, gated by `xsm_sysctl(XSM_PRIV, ...)` at `xen/common/sysctl.c:45`);
     - S3 resume `enable_nonboot_cpus()` (`xen/arch/x86/acpi/power.c:308`, reached only via `XENPF_enter_acpi_sleep`, gated by `xsm_platform_op(XSM_PRIV, ...)`).
     - `xen/arch/x86/pv/shim.c:866` is not built in Qubes (`CONFIG_XEN_GUEST` not set).
   - The permanent trampoline page at `trampoline_phys` is removed from dom0/guest IOMEM ranges by `remove_xen_ranges()` (`xen/arch/x86/setup.c:2274`) and mapped RO+X in Xen (`xen/arch/x86/x86_64/mm.c:729`). No guest, stub domain, or driver domain (isolated behind IOMMU with `CONFIG_IOMMU_QUARANTINE_BASIC=y`) can trigger SIPI or modify the trampoline page.
   - All 6 symbols remain `BOOT` (with post-boot AP/S3 reuse limited to `D0`/dom0-only paths; 0 functions move to `G`).

## Per-Function Summary

| File | Function | Setup Class | Verified Class | Reachability |
|---|---|---:|---:|---|
| `xen/arch/x86/boot/reloc.c` | `alloc_mem` | BOOT | BOOT | Boot only (`head.S:517 -> reloc`) |
| `xen/arch/x86/boot/reloc.c` | `zero_mem` | BOOT | BOOT | Boot only (`head.S:517 -> reloc -> mbi2_reloc`) |
| `xen/arch/x86/boot/reloc.c` | `copy_mem` | BOOT | BOOT | Boot only (`head.S:517 -> reloc`) |
| `xen/arch/x86/boot/reloc.c` | `copy_string` | BOOT | BOOT | Boot only (`head.S:517 -> reloc`) |
| `xen/arch/x86/boot/reloc.c` | `pvh_info_reloc` | BOOT | BOOT | Not built (`CONFIG_PVH_GUEST` off; boot only if enabled) |
| `xen/arch/x86/boot/reloc.c` | `mbi_reloc` | BOOT | BOOT | Boot only (`head.S:517 -> reloc`) |
| `xen/arch/x86/boot/reloc.c` | `mbi2_reloc` | BOOT | BOOT | Boot only (`head.S:517 -> reloc`) |
| `xen/arch/x86/boot/reloc.c` | `reloc` | BOOT | BOOT | Boot only (`head.S:517`) |
| `xen/arch/x86/boot/trampoline.S` | `entry_SIPI16` | BOOT | BOOT | Boot + dom0-only AP online/S3 (`smpboot.c:570`, `XSM_PRIV`) |
| `xen/arch/x86/boot/trampoline.S` | `trampoline_start` | BOOT | BOOT | Base label aliasing `entry_SIPI16` (`head.S:713`) |
| `xen/arch/x86/boot/trampoline.S` | `trampoline_protmode_entry` | BOOT | BOOT | Boot + dom0-only AP online/S3 (`trampoline.S:58,253`) |
| `xen/arch/x86/boot/trampoline.S` | `start64` | BOOT | BOOT | Boot + dom0-only AP online/S3 (`trampoline.S:110`) |
| `xen/arch/x86/boot/trampoline.S` | `trampoline_boot_cpu_entry` | BOOT | BOOT | Boot only (`head.S:711`) |
| `xen/arch/x86/boot/trampoline.S` | `trampoline_perm_end` | BOOT | BOOT | Non-executable link-time boundary label (`xen.lds.S:433`) |
