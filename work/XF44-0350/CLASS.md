# Class Check — X44-0350

**Class changes:** 0 (no functions moved from `BOOT` to `G` or `D0`).

All 6 functions in chunk `X44-0350` (`xen/common/efi/boot.c:1429-2097`, tree `r44`) are marked `__init` and run exclusively during early UEFI/Xen bootstrap before dom0 is unpaused and before any HVM/PVH qube, PV stub domain, or driver domain can exist. Their code lives in `.init.text`, which `init_done()` (`xen/arch/x86/setup.c:853-872`) zeroes, unmaps, and returns to the Xen heap at the end of boot.

## Per-function class verification

| Function | Lines | Setup class | Final class | Callers and reachability justification |
|---|---:|---|---|---|
| `efi_start` | 1431-1731 | BOOT | BOOT (unchanged) | PE/COFF image entry point (`ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:22`). Invoked solely by UEFI firmware/bootloader before `efi_arch_post_exit_boot()` jumps to `__start_xen()`. No C callers anywhere in Xen; `.init.text` freed in `init_done()`. Inputs are trusted UEFI firmware tables, `LoadedImage`, and ESP config files. |
| `parse_efi_param` | 1739-1772 | BOOT | BOOT (unchanged) | Registered only via `custom_param("efi", parse_efi_param)` (`boot.c:1773`) in `.init.setup` (`__setup_start`..`__setup_end`), not as a runtime hypfs parameter (`custom_runtime_param`). Called exclusively by `parse_params()` (`xen/common/kernel.c:175`) <- `_cmdline_parse()` <- `cmdline_parse()` <- `__start_xen()` (`xen/arch/x86/setup.c:1217`) on Xen's trusted boot command line. |
| `copy_mapping` | 1775-1817 | BOOT | BOOT (unchanged) | Static `__init` helper called only by `efi_init_memory()` (`boot.c:1999,2012`) <- `arch_init_memory()` (`xen/arch/x86/mm.c:339`) <- `__start_xen()` (`xen/arch/x86/setup.c:2102`). |
| `ram_range_valid` | 1819-1828 | BOOT | BOOT (unchanged) | Static `__init` callback passed only to `copy_mapping(0, max_page, ram_range_valid, efi_l4t)` in `efi_init_memory()` (`boot.c:1999`). |
| `rt_range_valid` | 1830-1833 | BOOT | BOOT (unchanged) | Static `__init` callback passed only to `copy_mapping(..., rt_range_valid, efi_l4t)` in `efi_init_memory()` (`boot.c:2015`). |
| `efi_init_memory` | 1836-2087 | BOOT | BOOT (unchanged) | Called once at boot by `arch_init_memory()` (`xen/arch/x86/mm.c:339`) <- `__start_xen()` (`xen/arch/x86/setup.c:2102`) on the trusted UEFI memory map collected in `efi_exit_boot()`. |

## Check of post-boot runtime consumers of boot-initialized state

- **`efi_l4_mfn` / `efi_l4t` and `efi_memmap`:** Built by `efi_init_memory()` (`boot.c:1996-2086`) and consumed post-boot by `efi_rs_enter()` (`xen/common/efi/runtime.c:87`, via `efi_get_time()`, `efi_reset_system()`, and `efi_runtime_call()`) and `efi_get_info()` (`runtime.c:217`). The only hypercall entry points are `do_platform_op(XENPF_firmware_info)` (`xen/arch/x86/platform_hypercall.c:469`) and `do_platform_op(XENPF_efi_runtime_call)` (`platform_hypercall.c:494`), both strictly gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:254`. Under Qubes OS defaults (`CONFIG_XSM` disabled in `xen/.config`), `xsm_platform_op` resolves in `xen/include/xsm/dummy.h:606-610` to `xsm_default_action(XSM_PRIV, current->domain, NULL)`, which requires `is_control_domain(current->domain)` (dom0 only). No HVM/PVH qube, PV stub domain, or driver domain can reach these paths.
- **`l1tf_safe_maddr`:** Updated monotonically (`max(...)`) by `efi_init_memory()` (`boot.c:1872-1874`) from trusted UEFI memory descriptors before `.rodata` / `__ro_after_init` is write-protected in `init_done()` (`setup.c:876`). No guest data influences this computation.
