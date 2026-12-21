# Class Review — X44-0386

- Initial chunk class: `BOOT`
- Class changes: **5** (`BOOT` -> `D0`)
- Functions moved to `G`: **0**

## Functions moved to another class

| File | Function | Lines | Old Class | New Class | Justifying Path |
|---|---|---:|---|---|---|
| `xen/include/xen/acpi.h` | `acpi_get_cstate_limit` | 166-169 | `BOOT` | `D0` | Compiled only in `xen/drivers/acpi/pm-op.c` (class `D0`). Reached at runtime only via `__HYPERVISOR_sysctl` -> `do_sysctl()` (`xen/common/sysctl.c:32`) -> `xsm_sysctl(XSM_PRIV, op)` (`xen/common/sysctl.c:45`, `is_control_domain()` in `xen/include/xsm/dummy.h:181`) -> `XEN_SYSCTL_pm_op` (`xen/common/sysctl.c:177`) -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:353`, `XEN_SYSCTL_pm_op_get_max_cstate`, `op->cpuid == 0`). Never called at boot. |
| `xen/include/xen/acpi.h` | `acpi_set_cstate_limit` | 170-173 | `BOOT` | `D0` | Compiled only in `xen/drivers/acpi/pm-op.c` (class `D0`). Reached at runtime only via `do_sysctl()` -> `xsm_sysctl(XSM_PRIV, op)` -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:362`, `XEN_SYSCTL_pm_op_set_max_cstate`, `op->cpuid == 0`). Never called at boot. |
| `xen/include/xen/acpi.h` | `acpi_get_csubstate_limit` | 175-178 | `BOOT` | `D0` | Compiled only in `xen/drivers/acpi/pm-op.c` (class `D0`). Reached at runtime only via `do_sysctl()` -> `xsm_sysctl(XSM_PRIV, op)` -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:355`, `XEN_SYSCTL_pm_op_get_max_cstate`, `op->cpuid == 1`). Never called at boot. |
| `xen/include/xen/acpi.h` | `acpi_set_csubstate_limit` | 180-183 | `BOOT` | `D0` | Compiled only in `xen/drivers/acpi/pm-op.c` (class `D0`). Reached at runtime only via `do_sysctl()` -> `xsm_sysctl(XSM_PRIV, op)` -> `do_pm_op()` (`xen/drivers/acpi/pm-op.c:364`, `XEN_SYSCTL_pm_op_set_max_cstate`, `op->cpuid == 1`). Never called at boot. |
| `xen/include/xen/cper.h` | `cper_next_record_id` | 37-45 | `BOOT` | `D0` | Compiled only in `xen/arch/x86/cpu/mcheck/mce-apei.c` (class `D0`). Reached at runtime only during a fatal hardware MCE panic via `mc_panic()` (`xen/arch/x86/cpu/mcheck/mce.c:1695`) -> `mc_panic_dump()` -> `x86_mcinfo_dump_panic()`, or `mce_delayed_action()` `case MCER_RESET` (`mce.c:1801-1802`) -> `x86_mcinfo_dump()` (`mce.c:940`, guarded by `if ( is_mc_panic )`) -> `x86_mcinfo_apei_save()` (`mce.c:890`) -> `apei_write_mce()` (`mce-apei.c:74`). Never called at boot; `do_mca()` is gated by `xsm_do_mca(XSM_PRIV)` (`mce.c:1362`) and `vmce.c` never reaches this path. |

## Functions remaining in `BOOT` (or not built)

- **6 built `BOOT` functions (confirmed `BOOT`, 0 guest paths):**
  - `xen/include/xen/libelf.h`: `elf_set_vcpu` (361-364), `elf_xen_feature_set` (448-451), `elf_memcpy_unchecked` (468-469), `elf_memmove_unchecked` (470-471), `elf_memset_unchecked` (472-473) — in the hypervisor, all are reached exclusively from `__init` dom0 kernel construction (`pvh_load_kernel()` in `xen/arch/x86/hvm/dom0_build.c:646` and `dom0_construct()` in `xen/arch/x86/pv/dom0_build.c:358`).
  - `xen/include/xen/lz4.h`: `lz4_compressbound` (21-24) — in the hypervisor, called only from `__init unlz4()` (`xen/common/unlz4.c:66,112`) <- `__init decompress()` (`xen/common/decompress.c:32`) <- `__init bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) <- `pvh_load_kernel()` / `dom0_construct()`.
  - Note on userspace tools: `libelf` and `unlz4` are also compiled into `tools/libs/guest/`, which `tools-selection.tsv` excludes because Qubes OS boots qubes from dom0-supplied kernels (in-VM kernels are loaded inside the qube by GRUB) and never restores saved guest images.
- **12 not-built functions (`built=no` in `chunks/X44-0386.tsv` and absent from `meta/r44/build/dwarf-functions.tsv`):**
  - `xen/include/xen/acpi.h`: `acpi_boot_init` (126-129), `acpi_boot_table_init` (131-134) (`CONFIG_ACPI=y`); `acpi_get_cstate_limit` (186), `acpi_set_cstate_limit` (187), `acpi_get_csubstate_limit` (188), `acpi_set_csubstate_limit` (189) (`CONFIG_ACPI_CSTATE=1`); `acpi_dmar_init` (204), `acpi_dmar_zap` (205), `acpi_dmar_reinstate` (206) (`CONFIG_INTEL_IOMMU=y`).
  - `xen/include/xen/cper.h`: `uuid_le_cmp` (32-35) (only referenced by dead `#ifndef NDEBUG` function `apei_read_mce()`).
  - `xen/include/xen/libelf.h`: `elf_xen_feature_get` (452-455) (no hypervisor callers; only used in excluded `tools/libs/guest/`), `ELF_ADVANCE_DEST` (483-499) (zero callers in `r44`).
