# Reachability Class Check — X44-0332

No functions in chunk `X44-0332` were moved to another class. All 25 functions in `xen/arch/x86/hvm/dom0_build.c:1-1420` remain class `BOOT` under Qubes OS defaults (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_XSM` unset, `CONFIG_XEN_GUEST` unset, `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`, AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough).

## Verification of `xen/arch/x86/hvm/dom0_build.c` (25 functions — remains BOOT)

- Section and linkage:
  - 24 of the 25 functions are `static __init` helpers (`print_order_stats`, `modify_identity_mmio`, `pvh_populate_memory_range`, `pvh_steal_ram`, `pvh_add_mem_range`, `pvh_setup_vmx_realmode_helpers`, `pvh_setup_e820`, `pvh_init_p2m`, `pvh_populate_p2m`, `find_memory`, `check_load_address`, `find_kernel_memory`, `check_and_adjust_load_address`, `pvh_load_kernel`, `pvh_setup_cpus`, `acpi_count_intr_ovr`, `acpi_set_intr_ovr`, `pvh_setup_acpi_madt`, `acpi_memory_banned`, `pvh_acpi_table_allowed`, `pvh_acpi_xsdt_table_allowed`, `pvh_setup_acpi_xsdt`, `pvh_setup_acpi`, `pvh_setup_mmcfg`).
  - All three file-scope variables (`acpi_intr_overrides`, `intsrcovr`, `order_stats`) are `static __initdata`.
  - The sole non-static symbol is `int __init dom0_construct_pvh(const struct boot_domain *bd)` (`xen/arch/x86/hvm/dom0_build.c:1334-1410`), declared in `xen/arch/x86/include/asm/dom0_build.h:20`.
- Complete caller chain (verified by full-tree grep and `xenidx.py callers`):
  - `dom0_construct_pvh()` (`xen/arch/x86/hvm/dom0_build.c:1334`)
  - <- `construct_dom0()` (`xen/arch/x86/dom0_build.c:643`, `__init`, only when `is_hvm_domain(d)`)
  - <- `create_dom0()` (`xen/arch/x86/setup.c:1122`, `static __init`, sets `XEN_DOMCTL_CDF_hvm` only when `opt_dom0_pvh` is true at `:1055`)
  - <- `__start_xen()` (`xen/arch/x86/setup.c:2212`, `__init`)
- Post-boot unmapping and Qubes default:
  - In `r44`, `CONFIG_PV=y` sets `opt_dom0_pvh = !IS_ENABLED(CONFIG_PV)` (`false` at `xen/arch/x86/dom0_build.c:268`). Qubes OS boots dom0 as PV by default, so `dom0_construct_pvh()` does not execute unless an administrator passes `dom0=pvh` on Xen's command line.
  - `CONFIG_XEN_GUEST` is not set in `r44/xen/.config`, so `pv_shim` is compile-time `false`; there is no domU or late-domain path to `dom0_construct_pvh()`.
  - Once `__start_xen()` finishes boot, `init_done()` (`xen/arch/x86/setup.c:832-875`) unpauses dom0, unregisters the init virtual region, zeroes `__init_begin..__init_end`, destroys Xen's `.init` mappings, and frees those pages back to the xenheap before dom0 or any untrusted guest, stub domain, or driver domain runs.
- Data flow:
  - Every input read by `dom0_construct_pvh()` and its helpers comes from firmware tables (host E820, ACPI MADT/XSDT/RSDP, PCI MMCFG), Xen boot command-line options, and the bootloader-supplied dom0 kernel, initrd, and command line. No HVM/PVH qube, stub domain, or driver domain exists at boot or can supply inputs to any function in this file.
