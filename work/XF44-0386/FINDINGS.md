# Findings — X44-0386

No leads.

## Why no leads were raised

All 23 functions and all 997 lines across the four headers in chunk `X44-0386` (`xen/include/xen/acpi.h:1-211`, `xen/include/xen/cper.h:1-191`, `xen/include/xen/libelf.h:1-507`, `xen/include/xen/lz4.h:1-88`) in tree `r44` were reviewed for guest reachability and memory-safety defects:

- **Zero guest-reachable (G-class) functions:** None of the 23 functions can be reached by an HVM or PVH qube, a stub domain, or a PCI driver domain under Qubes OS defaults (`XSM` off / dummy policy in `xen/include/xsm/dummy.h`).
  - The four compiled C-state helpers in `xen/include/xen/acpi.h` (`acpi_get_cstate_limit`, `acpi_set_cstate_limit`, `acpi_get_csubstate_limit`, `acpi_set_csubstate_limit`) are only called by `do_pm_op()` (`xen/drivers/acpi/pm-op.c:353-364`) through `do_sysctl()` (`xen/common/sysctl.c:177`), after `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`) rejects every non-control domain with `-EPERM`.
  - `cper_next_record_id()` in `xen/include/xen/cper.h` is only called by `apei_write_mce()` (`xen/arch/x86/cpu/mcheck/mce-apei.c:74`) from `x86_mcinfo_dump()` (`xen/arch/x86/cpu/mcheck/mce.c:940`) when `is_mc_panic` is set during a fatal host hardware MCE panic (`mc_panic()` / `mce_delayed_action()` `MCER_RESET`). `do_mca()` is gated by `xsm_do_mca(XSM_PRIV)` (`mce.c:1362`) and `vmce.c` has no path to `apei_write_mce()` or `mc_panic()`.
  - The five compiled helpers in `xen/include/xen/libelf.h` (`elf_set_vcpu`, `elf_xen_feature_set`, `elf_memcpy_unchecked`, `elf_memmove_unchecked`, `elf_memset_unchecked`) and `lz4_compressbound()` in `xen/include/xen/lz4.h` are only reached in the hypervisor from `__init` dom0 boot code (`pvh_load_kernel`, `dom0_construct`, `bzimage_parse`, `decompress`, `unlz4`), whose `.init.text` is discarded after boot. Their userspace compilation under `tools/libs/guest/` is excluded in `tools-selection.tsv` because Qubes OS boots qubes from dom0-supplied kernels (in-VM kernels are loaded inside the qube by GRUB, never parsed by dom0 `libxenguest`).
  - The remaining 12 functions are not compiled in the Qubes `r44` hypervisor build (`built=no` in `chunks/X44-0386.tsv` and absent from `meta/r44/build/dwarf-functions.tsv`): nine `#else` stubs in `acpi.h` (`CONFIG_ACPI=y`, `CONFIG_ACPI_CSTATE=1`, `CONFIG_INTEL_IOMMU=y`), `uuid_le_cmp()` in `cper.h` (sole caller `apei_read_mce()` is dead code under `#ifndef NDEBUG`), `elf_xen_feature_get()` in `libelf.h` (no hypervisor callers), and `ELF_ADVANCE_DEST()` in `libelf.h` (zero callers anywhere in `r44`).

- **Zero memory-safety `code-note` defects:**
  - `acpi.h`: `max_allowed_cstate` and `max_csubstate` are only compared against `cx->type` and MWAIT substate values in `cpu_idle.c`/`mwait-idle.c` (never used as array indices). `BAD_MADT_ENTRY` and `ACPI_MADT_GET_*` are used only on trusted firmware MADT tables at boot.
  - `cper.h`: `uuid_le_cmp()` compares two 16-byte `uuid_le` values without padding; `cper_next_record_id()` maintains a 64-bit monotonic counter with no pointer or buffer manipulation.
  - `libelf.h`: `elf_xen_feature_set()` / `elf_xen_feature_get()` already include the unsigned shift fix (`1U << (nr & 31)`, upstream commit `9e7c26ad85`), and all call sites pass bounded feature indices (`< 16 < 32 * XENFEAT_NR_SUBMAPS`). `elf_memcpy_unchecked()` (via `elf_store_val`/`elf_store_field`), `elf_memmove_unchecked()` (via `elf_memcpy_safe`), and `elf_memset_unchecked()` (via `elf_memset_safe` or fixed `sizeof(...)` struct/array clears) are all bounds-checked or fixed-size. `ELF_ADVANCE_DEST()` checks `dest_base == NULL` and `dest_size >= amount` before advancing.
  - `lz4.h`: `lz4_compressbound(size_t isize)` has no generic overflow guard if passed a value near `SIZE_MAX`, but both call sites (`xen/common/unlz4.c:66,112`) pass the compile-time constant `LZ4_DEFAULT_UNCOMPRESSED_CHUNK_SIZE` (`8 << 20`, 8 MiB), so overflow is not triggerable even by dom0.

## Upstream and XSA history cross-check

- **Newest upstream (`/srv/qubes-lab/repos/xen`):** All four headers in `r44` are byte-identical to newest upstream.
- **XSA history (`xsa-history.tsv`):**
  - `xen/include/xen/acpi.h`: `XSA-59` (`1cc37ba8dbd8`, added `acpi_hest_init()` prototype for firmware-first AER handling).
  - `xen/include/xen/libelf.h`: `XSA-55` (`13e2c808f7ea`, removed `elf_sval`/`elf_access_signed` and added `elf_ptrval` bounds-checked accessors) and `XSA-164` (`fb08f7d009a6`, added `elf_set_xdest()` to zero stack ELF headers in `elf_load_bsdsyms()`). No regression of either fix exists in `r44`.
  - `xen/include/xen/cper.h`, `xen/include/xen/lz4.h`: no prior XSAs.
- **`r43` comparison:** `cper.h`, `libelf.h`, and `lz4.h` are identical between `r43` and `r44`; `acpi.h` differs only in splitting `max_cstate` into `max_usable_cstate`/`max_allowed_cstate` and minor declaration/macro updates (same class and reachability).
