# Reachability Class Check — X44-0340

No functions in chunk `X44-0340` (`xen/arch/x86/setup.c:1130-2362`, tree `r44`) were moved to another class. All 5 functions remain class `BOOT` under Qubes OS defaults (`CONFIG_XSM` unset, `CONFIG_LATE_HWDOM` unset, `CONFIG_PV_SHIM` / `CONFIG_XEN_GUEST` unset, `CONFIG_PV32` unset, `CONFIG_KEXEC` unset, `CONFIG_DEBUG` unset, dummy XSM policy in `xen/include/xsm/dummy.h`).

Because `CONFIG_LATE_HWDOM` depends on `XSM && X86` (`xen/common/Kconfig:455-458`) and is disabled in Qubes `xen/.config`, `__hwdom_init` expands to `__init` (`xen/include/xen/init.h:81`). Every function in this chunk is linked into `.init.text`, runs at most once during BSP boot before dom0 is unpaused, and is zeroed, unmapped, and returned to the xenheap by `init_done()` (`xen/arch/x86/setup.c:853-870`) before any guest or dom0 code executes.

## Per-function verification

### `__start_xen` (`xen/arch/x86/setup.c:1134-2245` — remains BOOT)
- Section: `void asmlinkage __init noreturn`.
- Callers: entered exclusively from early boot assembly `xen/arch/x86/boot/x86_64.S:101` (`tailcall __start_xen`) or the EFI boot trampoline `xen/arch/x86/efi/efi-boot.h:275` (`movabs $__start_xen, %[rip]`).
- Exits via inline jump to `reinit_bsp_stack()` (`setup.c:2241-2243`) -> `init_done()` (`setup.c:946`), which frees `.init`.
- Inputs: bootloader multiboot info, Xen command line, boot modules (dom0 kernel/initrd/microcode), and firmware tables (E820, EFI, ACPI, DMI, MP, VBE/EDID/EDD). All are trusted under the Qubes OS threat model. No guest, stub domain, or driver domain exists when `__start_xen()` runs.

### `init_xen_cap_info` (`xen/arch/x86/setup.c:2247-2265` — remains BOOT)
- Section: `static int __init cf_check`, registered via `__initcall(init_xen_cap_info)` (`setup.c:2266`).
- Callers: invoked once during boot by `do_initcalls()` <- `__start_xen()` (`setup.c:2174`), before `create_dom0()`.
- Inputs: compile-time `IS_ENABLED(CONFIG_PV)`, boot-time `opt_pv32` (0 under `!CONFIG_PV32`), and hardware-probed `hvm_enabled`. No attacker-controlled data reaches it.
- Note on guest-visible output: writes up to 77 bytes plus NUL (61 bytes plus NUL in Qubes without `CONFIG_PV32`) into zero-initialized `char __ro_after_init xen_cap_info[128]` (`xen/common/kernel.c:39`) using `safe_strcat()`. Guests later read `xen_cap_info` via `do_xen_version(XENVER_capabilities / XENVER_capabilities2)` (`xen/common/kernel.c:536,604-606`), which zeroes the stack reply buffer and copies only the NUL-terminated string.

### `remove_xen_ranges` (`xen/arch/x86/setup.c:2268-2314` — remains BOOT)
- Section: `int __hwdom_init` (`__init` under Qubes `!CONFIG_LATE_HWDOM`).
- Callers: called exclusively from `arch_iommu_hwdom_init()` (`xen/drivers/passthrough/x86/iommu.c:486`) <- `intel_iommu_hwdom_init()` (`vtd/iommu.c:1445`) / `amd_iommu_hwdom_init()` (`amd/pci_amd_iommu.c:402`) <- `iommu_hwdom_init()` (`drivers/passthrough/iommu.c:267`).
- Under Qubes `!CONFIG_LATE_HWDOM`, `late_hwdom_init()` (`xen/common/domain.c:542-592`) compiles to `return 0;`, so `iommu_hwdom_init()` is reached only from `dom0_construct_pv()` (`xen/arch/x86/pv/dom0_build.c:1033`) or `dom0_construct_pvh()` (`xen/arch/x86/hvm/dom0_build.c:1373`) <- `create_dom0()` <- `__start_xen()` (`setup.c:2212`).
- Inputs: Xen-allocated `struct rangeset *map` populated from firmware `e820` in `arch_iommu_hwdom_init()`; removes fixed Xen physical ranges (`trampoline_start..trampoline_end`, `_stext..__2M_rodata_end`, `__2M_rwdata_start..__2M_rwdata_end` minus unused `ebmalloc_mem`). No guest input.

### `io_bitmap_cb` (`xen/arch/x86/setup.c:2316-2332` — remains BOOT)
- Section: `static int __hwdom_init cf_check` (`__init` under Qubes `!CONFIG_LATE_HWDOM`).
- Callers: `static`, passed exclusively as the callback to `rangeset_report_ranges()` inside `setup_io_bitmap()` (`setup.c:2343`).
- Under Qubes defaults (`!CONFIG_LATE_HWDOM`, PV dom0), `setup_io_bitmap(dom0)` returns at line 2336 (`!is_hvm_domain(d)`), so `io_bitmap_cb` is never even invoked on PV dom0 and runs only at boot on PVH dom0. No guest input.

### `setup_io_bitmap` (`xen/arch/x86/setup.c:2334-2352` — remains BOOT)
- Section: `void __hwdom_init` (`__init` under Qubes `!CONFIG_LATE_HWDOM`).
- Callers: `__start_xen()` (`setup.c:2227`, passing `dom0`). The other call site in `late_hwdom_init()` (`xen/common/domain.c:580-581`) is compiled out under `#ifdef CONFIG_LATE_HWDOM`.
- Inputs: `dom0` and Xen-initialized `dom0->arch.ioport_caps`. Returns immediately on Qubes PV dom0 (`!is_hvm_domain(d)`), and even on PVH dom0 runs only once at boot before `.init` is freed. No guest input.

## Class changes

None (0 functions moved).
