# Reachability Class Check - X44-0351

- **Chunk:** `X44-0351` (`tree r44`, Xen 4.22.0 + `qubes-vmm-xen` `main` `9b0525df4bcc`, initial class `BOOT`)
- **Files:** `xen/common/efi/ebmalloc.c:1-74` (3 functions), `xen/common/efi/efi.h:1-79` (1 function), `xen/common/efi/pe.c:1-102` (2 functions)
- **Class changes:** `2` functions moved from `BOOT` to `D0`; `0` functions moved to `G`; `4` functions remain `BOOT`.

No function in chunk `X44-0351` is reachable by an HVM or PVH qube, a PV64 stub domain, or a driver domain with PCI passthrough under Qubes OS defaults (`# CONFIG_XSM is not set`, `# CONFIG_PV32 is not set`, `CONFIG_TBOOT=y`, `XEN_BUILD_EFI=y`), either directly or via data dom0 or the toolstack passes on.

Two functions execute post-boot on dom0-only `do_platform_op()` hypercall paths and are therefore moved from `BOOT` to `D0`.

## Functions moved to another class (`BOOT` -> `D0`, 2 functions)

| File | Function | Lines | Initial | Final | Path justifying move |
|---|---|---:|---|---|---|
| `xen/common/efi/ebmalloc.c` | `efi_boot_mem_unused` | 40-53 | `BOOT` | `D0` | Compiled into runtime `.text` (`ebmalloc.o`, not `__init`). In addition to boot-only callers (`__start_xen` at `xen/arch/x86/setup.c:1659,1662`, `__hwdom_init remove_xen_ranges` at `setup.c:2292` <- `arch_iommu_hwdom_init` at `xen/drivers/passthrough/x86/iommu.c:486`, and `__init free_ebmalloc_unused_mem` at `ebmalloc.c:59`), it is called post-boot on ACPI S3 suspend when running under Intel TXT (`CONFIG_TBOOT=y` in Qubes `xen/.config`): `do_platform_op(XENPF_enter_acpi_sleep)` (`xen/arch/x86/platform_hypercall.c:502`) -> `acpi_enter_sleep()` (`xen/arch/x86/acpi/power.c:330`) -> `enter_state(ACPI_STATE_S3)` (`power.c:237`) -> `do_suspend_lowlevel()` -> `wakeup_prot.S:31` -> `acpi_enter_sleep_state(ACPI_STATE_S3)` (`power.c:458`) -> `tboot_sleep()` (`power.c:448`) -> `tboot_shutdown(TB_SHUTDOWN_S3)` (`xen/arch/x86/tboot.c:340`). |
| `xen/common/efi/efi.h` | `efi_memory_descriptor_len` | 59-77 | `BOOT` | `D0` | `static inline` helper called at runtime by `efi_get_info()` (`xen/common/efi/runtime.c:269`, `case XEN_FW_EFI_MEM_INFO:`) and its compat compilation `efi_compat_get_info()` (`xen/common/efi/compat.c:4,30`; `CONFIG_PV32` is unset in Qubes) via `do_platform_op(XENPF_firmware_info)` -> `case XEN_FW_EFI_INFO:` (`xen/arch/x86/platform_hypercall.c:469`). Both `xen/common/efi/runtime.c` and `xen/common/efi/compat.c` are classed `D0` in `scope.tsv`, so `efi_memory_descriptor_len` (and header `xen/common/efi/efi.h` under the wave header rule) moves `BOOT` -> `D0`. Also called at boot by `efi_arch_process_memory_map()` (`xen/arch/x86/efi/efi-boot.h:162`), `get_esrt_size()` (`xen/common/efi/boot.c:684`), and `efi_init_memory()` (`boot.c:1856`). |

## Privilege gates verified (why 0 functions move to `G`)

1. **`do_platform_op()` / `compat_platform_op()` (`xen/arch/x86/platform_hypercall.c:242-256`):**
   - Immediately after copying the top-level `xen_platform_op` struct and validating `XENPF_INTERFACE_VERSION`, line 254 enforces `xsm_platform_op(XSM_PRIV, op->cmd)`.
   - Under Qubes defaults (`# CONFIG_XSM is not set`), `xsm_platform_op()` (`xen/include/xsm/dummy.h:606-610`) calls `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`), which permits only `is_control_domain(current->domain)` (dom0) and returns `-EPERM` to all HVM/PVH qubes, PV64 stub domains, and PCI-passthrough driver domains.
   - Neither `XENPF_firmware_info` (`XEN_FW_EFI_INFO` -> `efi_get_info()`) nor `XENPF_enter_acpi_sleep` (`acpi_enter_sleep()` -> `tboot_shutdown()`) is reachable before this check.
   - Grep across `r44/tools/` confirms zero toolstack references to `XENPF_firmware_info`, `XEN_FW_EFI_INFO`, `XEN_FW_EFI_MEM_INFO`, `efi_get_info`, or `XENPF_enter_acpi_sleep`; both hypercalls are driven strictly by the dom0 kernel, and neither forwards guest-controlled inputs into `efi_memory_descriptor_len()` (which reads only boot-populated `efi_memmap`) or `efi_boot_mem_unused()` (which reads only internal `ebmalloc_mem`/`ebmalloc_allocated`).

2. **Remaining 4 functions stay `BOOT` (`__init`, `.init.text`, freed before any domain runs):**
   - `ebmalloc` (`xen/common/efi/ebmalloc.c:28-38`, `__init`): called solely during early UEFI boot before `ExitBootServices()` by `place_string()` (`xen/arch/x86/efi/efi-boot.h:132` <- `efi_arch_handle_cmdline`, `efi_arch_handle_module`) and `efi_arch_allocate_mmap_buffer()` (`efi-boot.h:226` <- `efi_exit_boot` at `xen/common/efi/boot.c:1363` <- `efi_start` / `efi_multiboot2`).
   - `free_ebmalloc_unused_mem` (`xen/common/efi/ebmalloc.c:55-74`, `__init`): called solely by `efi_init_memory()` (`xen/common/efi/boot.c:1846`) <- `arch_init_memory()` (`xen/arch/x86/mm.c:339`) <- `__start_xen()` (`xen/arch/x86/setup.c:2102`).
   - `pe_name_compare` (`xen/common/efi/pe.c:34-53`, `static bool __init`, in `pe.init.o`): called solely by `pe_find_section()` (`pe.c:86`).
   - `pe_find_section` (`xen/common/efi/pe.c:55-102`, `__init`, in `pe.init.o`): called solely by `read_section()` (`xen/common/efi/boot.c:922`) <- `efi_start()` (`boot.c:1547,1605,1618,1629`) and `efi_arch_cfg_file_late()` (`efi-boot.h:301` <- `boot.c:1672`) on Xen's own `xen.efi` image (`loaded_image->ImageBase` / `ImageSize`).
