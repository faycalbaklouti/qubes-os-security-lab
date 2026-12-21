# Class Check - Chunk X43-0117 (`r43`)

- **Assigned class:** `BOOT`
- **Files:** `xen/common/efi/efi.h:1-74` (1 function), `xen/common/efi/pe.c:1-156` (2 functions)
- **Result:** 1 function moved (`BOOT` -> `D0`), 0 functions moved to `G`, 2 functions remain `BOOT`.

## Functions Moved to Another Class

| File | Function | Lines | Old Class | New Class | Justifying Path |
|---|---|---:|---|---|---|
| `xen/common/efi/efi.h` | `efi_memory_descriptor_len` | 56-74 | `BOOT` | `D0` | `static inline` helper (added by Qubes patch `0620-Validate-EFI-memory-descriptors.patch`) called post-boot by `efi_get_info()` (`xen/common/efi/runtime.c:268`, `case XEN_FW_EFI_MEM_INFO:`) and its compat build `efi_compat_get_info()` (`xen/common/efi/compat.c:4,30`; `CONFIG_PV32` is unset in Qubes `r43/xen/.config`) via `do_platform_op(XENPF_firmware_info)` -> `case XEN_FW_EFI_INFO:` (`xen/arch/x86/platform_hypercall.c:426-428`). Both `xen/common/efi/runtime.c` and `xen/common/efi/compat.c` are classed `D0` in `scope.tsv`, so under the wave header rule `efi_memory_descriptor_len` (and header `xen/common/efi/efi.h`) moves `BOOT` -> `D0`. Also called at boot by `efi_arch_process_memory_map()` (`xen/arch/x86/efi/efi-boot.h:167`), `get_esrt_size()` (`xen/common/efi/boot.c:597`), and `efi_init_memory()` (`xen/common/efi/boot.c:1695`). |

### Why `efi_memory_descriptor_len` Is `D0` and Not `G`

- `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:217-231`) executes `xsm_platform_op(XSM_PRIV, op->cmd)` at line 229 before entering the `switch ( op->cmd )` dispatch to `XENPF_firmware_info` -> `XEN_FW_EFI_INFO` -> `efi_get_info()` (line 427).
- Under Qubes OS 4.3 defaults (`CONFIG_XSM` is unset in `r43/xen/.config`), `xsm_platform_op()` (`xen/include/xsm/dummy.h:611-615`) invokes `xsm_default_action(XSM_PRIV, current->domain, NULL)` (`dummy.h:97-100`), which succeeds only when `is_control_domain(src)` is true (dom0 only) and returns `-EPERM` for HVM/PVH guests, PV stub domains, and driver domains.
- Searching `r43/tools/` for `XENPF_firmware_info`, `XEN_FW_EFI_INFO`, `XEN_FW_EFI_MEM_INFO`, and `efi_get_info` returns zero matches, confirming no toolstack path forwards guest-controlled input into `efi_get_info()`. Even when dom0 calls `XEN_FW_EFI_MEM_INFO`, `efi_memory_descriptor_len(desc)` reads only firmware-populated `efi_memmap` descriptors, never the caller's `info->mem` fields.

## Functions Remaining `BOOT` (Unchanged)

- `pe_name_compare` (`xen/common/efi/pe.c:84-103`, `static bool __init`, compiled into `pe.init.o`): called solely by `pe_find_section()` (`pe.c:140`).
- `pe_find_section` (`xen/common/efi/pe.c:105-156`, `__init`, compiled into `pe.init.o`): called solely by `read_section()` (`xen/common/efi/boot.c:814`) <- `efi_start()` (`boot.c:1390,1446,1453,1463`) and `efi_arch_cfg_file_late()` (`xen/arch/x86/efi/efi-boot.h:300` <- `boot.c:1505`) on `loaded_image->ImageBase` / `ImageSize` of Xen's own `xen.efi` image before `ExitBootServices()`. Freed after boot before dom0 or any guest runs.
