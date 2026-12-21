# Class Review - X43-0116 (`xen/common/efi/boot.c:1261-1936`, tree `r43`)

Class changes: **0** (all 6 functions remain `BOOT`).

Every function in `X43-0116` is annotated `__init` and runs exclusively during early UEFI/Xen bootstrap before dom0 is unpaused and before any untrusted HVM/PVH qube, PV stub domain, or driver domain exists. Their code resides in `.init.text`, which `init_done()` (`xen/arch/x86/setup.c:734-777`) zeroes, unmaps, and returns to the Xen heap at the end of boot.

## Per-function class verification

| Function | Lines (`r43`) | Setup class | Reviewed class | Caller and reachability proof |
|---|---:|---|---|---|
| `efi_start` | 1263-1570 | BOOT | BOOT (unchanged) | PE/COFF entry point (`ENTRY(efi_start)` in `xen/arch/x86/xen.lds.S:19`). Invoked only by UEFI firmware/bootloader before `efi_arch_post_exit_boot()` jumps to `__start_xen()`. Zero C callers in Xen (`xenidx.py callers` and tree-wide grep). Consumes only trusted UEFI firmware tables, `LoadedImage`, and ESP config files. |
| `parse_efi_param` | 1578-1611 | BOOT | BOOT (unchanged) | Registered solely via `custom_param("efi", parse_efi_param)` (`boot.c:1612`) in `.init.setup` (`__setup_start..__setup_end`), not as a runtime hypfs parameter (`custom_runtime_only_param`). Invoked once at boot by `parse_params()` (`xen/common/kernel.c:175`) <- `_cmdline_parse()` <- `cmdline_parse()` <- `__start_xen()` (`xen/arch/x86/setup.c:1039`) on Xen's trusted boot command line. |
| `copy_mapping` | 1614-1656 | BOOT | BOOT (unchanged) | `static __init` helper called solely by `efi_init_memory()` (`boot.c:1838, 1851`) <- `arch_init_memory()` (`xen/arch/x86/mm.c:351`) <- `__start_xen()` (`xen/arch/x86/setup.c:1937`). |
| `ram_range_valid` | 1658-1667 | BOOT | BOOT (unchanged) | `static __init` callback passed solely to `copy_mapping(0, max_page, ram_range_valid, efi_l4t)` at `boot.c:1838`. |
| `rt_range_valid` | 1669-1672 | BOOT | BOOT (unchanged) | `static __init` callback passed solely to `copy_mapping(..., rt_range_valid, efi_l4t)` at `boot.c:1854`. |
| `efi_init_memory` | 1675-1926 | BOOT | BOOT (unchanged) | Called once at boot by `arch_init_memory()` (`xen/arch/x86/mm.c:351`) <- `__start_xen()` (`xen/arch/x86/setup.c:1937`) on the trusted UEFI memory map collected in `efi_exit_boot()`. |

## Post-boot consumers of state populated by this chunk

- **`efi_l4_mfn`, `efi_memmap`, and `efi_fw_vendor`:** Populated by `efi_init_memory()` (`boot.c:1827-1925`) and used post-boot by `efi_rs_enter()` (`xen/common/efi/runtime.c:82-128`), `efi_get_info()` (`runtime.c:224-316`), and `efi_runtime_call()` (`runtime.c:364-700`). Hypercall access is exclusively via `do_platform_op()` (`XENPF_firmware_info` at `xen/arch/x86/platform_hypercall.c:427` and `XENPF_efi_runtime_call` at `platform_hypercall.c:453`), which enforces `xsm_platform_op(XSM_PRIV, op->cmd)` at `platform_hypercall.c:229`. Under Qubes OS defaults (`CONFIG_XSM` is disabled in `xen/.config`), `xen/include/xsm/dummy.h:611-615` enforces `XSM_PRIV` (`is_control_domain(current->domain)`), blocking HVM/PVH qubes, stub domains, and driver domains.
- **`l1tf_safe_maddr`:** Updated monotonically (`max(...)`) in `efi_init_memory()` (`boot.c:1711-1713`) from trusted UEFI memory descriptors before `.rodata` / `__ro_after_init` is write-protected in `init_done()` (`setup.c:775-777`). No attacker-controlled data reaches this calculation.
