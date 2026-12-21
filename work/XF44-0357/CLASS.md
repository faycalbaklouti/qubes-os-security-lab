# Reachability Class Check — X44-0357

Chunk `X44-0357` (`r44`, Xen 4.22.0 + qubes-vmm-xen `main` queue, 1,488 lines, 43 functions across `xen/common/pdx.c`, `xen/common/percpu.c`, `xen/common/unlz4.c`, and `xen/common/unlzma.c`) was initially classed `BOOT` by the setup lane.

Class verification under Qubes OS defaults (`CONFIG_XSM` unset so `xen/include/xsm/dummy.h` governs hypercalls; `CONFIG_PDX_OFFSET_COMPRESSION=y` with `CONFIG_PDX_OFFSET_TBL_ORDER=6`; `CONFIG_SPECULATIVE_HARDEN_BRANCH=y`; AppVMs as PVH, HVM qubes with PV64 Linux stub domains, driver domains with PCI passthrough) moved **7 functions** to another class:
- **1 function moved `BOOT -> G`:** `xen/common/pdx.c:__mfn_valid`
- **6 functions moved `BOOT -> D0`:** `xen/common/pdx.c:set_pdx_range`, `xen/common/pdx.c:pdx_is_region_compressible` (lines 321-328), `xen/common/percpu.c:init_percpu_area`, `xen/common/percpu.c:_free_percpu_area`, `xen/common/percpu.c:free_percpu_area`, `xen/common/percpu.c:cpu_percpu_callback`

The remaining **36 functions** stay in `BOOT` (33 compiled `__init` boot/SRAT/decompressor functions and 3 `not-built` `CONFIG_PDX_MASK_COMPRESSION` variants).

## Functions Moved to Another Class (7)

### 1. `xen/common/pdx.c:__mfn_valid` (lines 38-56) — `BOOT -> G`
- **Why it moves to `G`:** `xen/arch/x86/include/asm/page.h:263` defines `#define mfn_valid(mfn) __mfn_valid(mfn_x(mfn))`. Because `mfn_valid()` is a macro, `xenidx.py callers` misses its call sites; grep shows ~205 runtime call sites across guest-reachable Xen paths, passing guest-controlled MFNs/GFNs directly into `__mfn_valid()`:
  - PV stubdomain page-table updates: `HYPERVISOR_mmu_update` -> `mod_l1_entry()` -> `get_page_from_l1e()` -> `mfn_valid(_mfn(mfn))` (`xen/arch/x86/mm.c:870`).
  - Grant table hypercalls: `do_grant_table_op()` -> `gnttab_transfer()` -> `mfn_valid(mfn)` (`xen/common/grant_table.c:2328`); `map_grant_ref()` -> `mfn_valid(mfn)` (`xen/common/grant_table.c:1147`); `gnttab_setup_table()` / `gnttab_get_status_frames()` (`xen/common/grant_table.c:3615`).
  - Memory hypercalls: `do_memory_op()` -> `guest_remove_page()` (`xen/common/memory.c:300`), `populate_physmap()` / `decrease_reservation()` (`xen/common/memory.c:480,804`).
  - HVM/PVH P2M and emulation: `xen/arch/x86/mm/p2m.c:351,556,645,1952,2076`, `xen/arch/x86/mm/p2m-ept.c:523,915`, `xen/arch/x86/hvm/emulate.c:190`, `xen/arch/x86/pv/ro-page-fault.c:395`.
- **Audit result:** Reviewed against bug classes `a`–`l` (`XEN-FINDER.template.md` METHOD step 4); verdict `clean`.

### 2. `xen/common/pdx.c:set_pdx_range` (lines 58-67) — `BOOT -> D0`
- **Why it moves to `D0`:** In addition to four boot calls in `xen/arch/x86/setup.c:__start_xen` (`:1340,:1563,:1751,:1805`), it is reached at runtime via:
  - `do_platform_op()` (`xen/arch/x86/platform_hypercall.c:242`, gated by `xsm_platform_op(XSM_PRIV, op->cmd)` at `:254`, which allows only `is_control_domain(current->domain)` under `!CONFIG_XSM`) -> `case XENPF_mem_hotadd:` (`:789-793`) -> `memory_add()` (`xen/arch/x86/x86_64/mm.c:1206`) -> `set_pdx_range(spfn, epfn)` (`:1285`).

### 3. `xen/common/pdx.c:pdx_is_region_compressible` (lines 321-328) — `BOOT -> D0`
- **Why it moves to `D0`:** This is the compiled `CONFIG_PDX_OFFSET_COMPRESSION` variant. Besides boot callers (`xen/arch/x86/srat.c:srat_parse_regions:309`, `xen/common/efi/boot.c:ram_range_valid:1825`, `efi_init_memory:1957`), it is called at runtime via:
  - `do_platform_op(XENPF_mem_hotadd)` (`xen/arch/x86/platform_hypercall.c:790`, `XSM_PRIV`) -> `memory_add()` (`xen/arch/x86/x86_64/mm.c:1217`) -> `mem_hotadd_check()` (`:1142`) -> `pdx_is_region_compressible(mem_base, mem_npages)` (`:1157`).

### 4. `xen/common/percpu.c:init_percpu_area` (lines 28-46) — `BOOT -> D0`
- **Why it moves to `D0`:** Invoked from `cpu_percpu_callback()` (`xen/common/percpu.c:81`, `CPU_UP_PREPARE`) during boot (`__start_xen:2150`) and at runtime via dom0-only hypercalls:
  - `do_platform_op()` (`XSM_PRIV`, `platform_hypercall.c:254`): `XENPF_cpu_online` (`:752` -> `cpu_up_helper` -> `cpu_up`), `XENPF_core_parking` (`:795` -> `core_parking_helper` -> `cpu_up`), `XENPF_enter_acpi_sleep` (`:502` -> `enter_state` -> `enable_nonboot_cpus` -> `cpu_up`).
  - `do_sysctl()` (`XSM_PRIV`, `xen/common/sysctl.c:45`): `XEN_SYSCTL_cpu_hotplug` (`xen/arch/x86/sysctl.c:126` -> `cpu_up_helper` -> `cpu_up`).

### 5. `xen/common/percpu.c:_free_percpu_area` (lines 54-62) — `BOOT -> D0`
- **Why it moves to `D0`:** RCU callback queued by `free_percpu_area()` (`xen/common/percpu.c:69`) during runtime dom0 CPU offline, core parking, failed CPU online/resume, and S3 suspend/resume paths (all gated by `XSM_PRIV`).

### 6. `xen/common/percpu.c:free_percpu_area` (lines 64-70) — `BOOT -> D0`
- **Why it moves to `D0`:** Invoked from `cpu_percpu_callback()` (`xen/common/percpu.c:88,93`) on `CPU_UP_CANCELED`, `CPU_DEAD`, `CPU_RESUME_FAILED`, and `CPU_REMOVE`, triggered at runtime by dom0 `do_platform_op` (`XENPF_cpu_offline`, `XENPF_cpu_online` rollback, `XENPF_core_parking`, `XENPF_enter_acpi_sleep`) and `do_sysctl` (`XEN_SYSCTL_cpu_hotplug`), all gated by `XSM_PRIV`.

### 7. `xen/common/percpu.c:cpu_percpu_callback` (lines 72-101) — `BOOT -> D0`
- **Why it moves to `D0`:** Registered on `cpu_chain` at boot by `percpu_presmp_init()` (`xen/common/percpu.c:110`) and invoked at runtime by `cpu_notifier_call_chain()` in `cpu_up()`, `cpu_down()`, and `enable_nonboot_cpus()` (`xen/common/cpu.c:138,166,182,246`), reachable from dom0 `do_platform_op` and `do_sysctl` (`XSM_PRIV`).

## Remaining Functions Kept in `BOOT` (36)

- **`xen/common/pdx.c` (11 functions):**
  - 8 built `__init` functions (`pfn_pdx_add_region`, `fill_mask`, `pdx_region_mask`, `pdx_init_mask`, `cmp_node`, `swp_node`, `pfn_pdx_compression_setup` [349-517], `pfn_pdx_compression_reset` [519-529]): all reside in `.init.text` (note `__init_or_mask_compr` expands to `__init` because `CONFIG_PDX_MASK_COMPRESSION` is unset), run only during `__start_xen` -> `srat_parse_regions`, and are unmapped after boot.
  - 3 `not-built` functions (`pdx_is_region_compressible` [230-234], `pfn_pdx_compression_setup` [236-297], `pfn_pdx_compression_reset` [299-309]): compiled out under `#ifdef CONFIG_PDX_MASK_COMPRESSION`.
- **`xen/common/percpu.c` (2 functions):**
  - `percpu_init_areas` (`__init`, called only from `__start_xen:1159`) and `percpu_presmp_init` (`__init` `presmp_initcall`, runs once at boot).
- **`xen/common/unlz4.c` (1 function) and `xen/common/unlzma.c` (22 functions):**
  - In the Xen hypervisor (`xen/common/Makefile:67`), both files are compiled as `unlz4.init.o` and `unlzma.init.o`; all symbols are placed in `.init.text`, called only via `decompress()` (`xen/common/decompress.c:26,32`) <- `bzimage_parse()` (`xen/arch/x86/bzimage.c:130`) <- `pv/hvm dom0_build` (`xen/arch/x86/pv/dom0_build.c:429`, `xen/arch/x86/hvm/dom0_build.c:667`) on the dom0 kernel image at boot, and unmapped after boot.
  - In `tools/libs/guest/`, `xg_dom_decompress_unsafe_lz4.c` and `xg_dom_decompress_unsafe_lzma.c` `#include` these files only when `CONFIG_LIBXC_MINIOS=y` (`tools/libs/guest/Makefile.common:58-66`). Linux dom0 `libxenguest` uses system `liblz4`/`liblzma` in `xg_dom_bzimageloader.c`, and Qubes OS boots qubes from dom0-supplied kernels (in-VM kernels are loaded inside the qube by GRUB/OVMF, not by dom0 `libxenguest`). Therefore no guest, stub domain, or driver domain can reach `unlz4.c` or `unlzma.c` under Qubes defaults.
