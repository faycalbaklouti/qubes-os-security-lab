# Bug-Class Review Checklist — X44-0152

Chunk: `X44-0152` | Tree: `r44` | File: `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436` (37 functions)

Build context checked: `xen/drivers/passthrough/amd/Makefile:5` builds `iommu_acpi.c` as `obj-bin-y += iommu_acpi.init.o` (`xen/Rules.mk:133` adds `-DINIT_SECTIONS_ONLY`), placing all functions and `user_ivmds`/`nr_ivmd` (`__initdata`, lines 1032-1033) into `.init.*` sections freed at the end of Xen boot. All four external symbols (`amd_iommu_detect_acpi`, `amd_iommu_get_ivrs_dev_entries`, `amd_iommu_update_ivrs_mapping_acpi`, `amd_iommu_get_supported_ivhd_type`) are `__init` and called only from `__init` functions (`acpi_ivrs_init` in `pci_amd_iommu.c:288` and `amd_iommu_prepare` in `iommu_init.c:1392`); the three `custom_param()` handlers (`parse_ivrs_ioapic`, `parse_ivrs_hpet`, `parse_ivmd_param`) execute only during early Xen boot command-line parsing.

## a. Sizes, counts, and indices: overflow, truncation, signedness, off-by-one, missing upper bound

Checked:
- Every `ivrs_mappings[]` index in `add_ivrs_mapping_entry` (lines 66-106), `reserve_unity_map_for_device` (lines 152, 194-195), `register_range_for_all_devices` (lines 230-231), `register_range_for_device` (lines 255, 273-274), and `register_range_for_iommu_devices` (lines 298-306). All IVHD and IVMD device parsers (`parse_ivmd_device_select:320`, `parse_ivmd_device_range:337-344`, `parse_ivhd_device_select:469`, `parse_ivhd_device_range:501-513`, `parse_ivhd_device_alias:538-545`, `parse_ivhd_device_alias_range:580-599`, `parse_ivhd_device_extended:625`, `parse_ivhd_device_extended_range:657-669`, `parse_ivhd_device_special:759`) bound `bdf`, `first_bdf`, `last_bdf`, and `alias_id` strictly `< ivrs_bdf_entries`, and all range loops use `unsigned int` loop variables to avoid `uint16_t` wraparound at `0xffff`.
- Every IVHD and IVRS length/offset loop in `parse_ivhd_device_padding` (line 454), `parse_ivhd_device_range` (line 488), `parse_ivhd_device_alias` (line 531), `parse_ivhd_device_alias_range` (line 567), `parse_ivhd_device_extended` (line 618), `parse_ivhd_device_extended_range` (line 644), `parse_ivhd_device_special` (line 752), `parse_ivhd_block` (lines 903, 927, 988), `parse_ivrs_table` (lines 1089, 1097, 1109), `detect_iommu_acpi` (lines 1172-1180), `get_last_bdf_ivhd` (lines 1198, 1205-1255), `get_last_bdf_acpi` (lines 1268-1281), and `get_supported_ivhd_type` (lines 1320-1342).
  - Observed in firmware-table parsers: `get_last_bdf_ivhd` (lines 1205-1243) checks only `block_length + sizeof(struct acpi_ivrs_de_header) <= ivhd_block->header.length` before reading 8- and 12-byte device entries and omits `UPDATE_LAST_BDF` on `alias.used_id` / `alias_range.alias.used_id` (later rejected by `alias_id >= ivrs_bdf_entries` in `parse_ivhd_device_alias*`); `get_supported_ivhd_type` (line 1320) reads `info` before verifying `table->length >= sizeof(struct acpi_table_ivrs)`; IVRS block loops (`parse_ivrs_table:1109`, `detect_iommu_acpi:1180`, `get_last_bdf_acpi:1281`, `get_supported_ivhd_type:1342`) assume firmware `ivrs_block->length != 0`; `parse_ivmd_block` (lines 390-405) does not reject `mem_length == 0` or 64-bit wrap of `start_addr + mem_length` from malformed firmware/cmdline; `parse_ivrs_ioapic` (line 711) assigns `unsigned long id` to `u8 ioapic_sbdf[idx].id` without checking width; `parse_ivmd_param` (lines 1391-1392, 1411-1412) shifts `start` and `end - start + 1` by `PAGE_SHIFT` without upper-bit validation on the boot cmdline.
- `ioapic_sbdf[]` indexing in `parse_ivrs_ioapic` (lines 699-712), `parse_ivhd_device_special` (lines 780-840), and `parse_ivrs_table` (lines 1128-1148). In `parse_ivrs_table` (lines 1128-1145), `ioapic_id_to_index()` returns `MAX_IO_APICS` when an IO-APIC is absent from the IVRS table; when `!amd_iommu_perdev_intremap`, execution falls through without `continue` and indexes `ioapic_sbdf[MAX_IO_APICS]` past the `MAX_IO_APICS`-element array (`iommu_intr.c:75`).
- `user_ivmds[]` indexing in `parse_ivmd_param` (lines 1373, 1404) and `parse_ivrs_table` (line 1115): bounded by `ARRAY_SIZE(user_ivmds)` (`8`).
- No guest-supplied sizes, counts, or indices reach this file.

Leads produced: `X44-0152-02`

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`

Checked:
- All array indexing sites (`ivrs_mappings[]`, `ioapic_sbdf[]`, `nr_ioapic_entries[]`, `user_ivmds[]`) across all 37 functions in `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436`.
- None of the indices originate from a guest, stub domain, or driver domain because all functions are `__init` in `iommu_acpi.init.o` and execute only during boot from firmware ACPI tables and the Xen boot command line.

Leads produced: none

## c. Guest memory double fetch and guest copy helpers

Checked:
- Searched `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436` for `copy_from_guest`, `copy_to_guest`, `__copy_`, `guest_handle`, and guest address pointers.
- Zero guest memory accesses or guest handles exist in this file; all pointer dereferences read Xen-mapped ACPI tables, static `__initdata`, or Xen heap allocations during boot.

Leads produced: none

## d. Locking, lock order, RCU, teardown races, and use-after-free

Checked:
- All 37 functions and file-scope data (`user_ivmds`, `nr_ivmd`) plus global state modified (`ivrs_mappings[]`, `amd_iommu` exclusion fields, `ioapic_sbdf[]`, `hpet_sbdf`, `amd_iommu_min_paging_mode`, `amd_iommu_acpi_info`, `shared_intremap_table`).
- Execution occurs single-threaded on the BSP during early boot (`cmdline_parse`, `acpi_ivrs_init`, `amd_iommu_prepare`) before AP bringup, domain creation, vCPU execution, or PCI device teardown. No locks are taken or dropped, and no RCU or teardown concurrency applies.

Leads produced: none

## e. Reference counts and error-path leaks/underflows

Checked:
- All 37 functions in `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436` for `get_page`, `put_page`, `get_domain`, `put_domain`, `rcu_lock_domain_by_id`, `rcu_unlock_domain`, and grant reference counts.
- No page, domain, or grant reference-count operations exist in this file.

Leads produced: none

## f. Error paths leaving state half-updated

Checked:
- `reserve_unity_map_for_device` (lines 147-201): checks paging mode and overlaps before `xmalloc` and list insertion.
- `register_range_for_all_devices` (lines 203-236): if `reserve_iommu_exclusion_range` succeeds on one IOMMU and returns `-EBUSY` on a later IOMMU, the earlier IOMMU retains the extended exclusion range while the fallback installs unity maps for `seg = 0`.
- `register_range_for_device` (lines 238-278) and `register_range_for_iommu_devices` (lines 280-311): if the first `reserve_unity_map_for_device` succeeds for `bdf` and the second fails for `req`, the error returns up to `amd_iommu_prepare` (`iommu_init.c:1443`), which runs `amd_iommu_init_cleanup()` freeing all `ivrs_mappings` and `unity_map` lists.
- `parse_ivhd_device_special` (lines 820-841): if `xmalloc_array` fails at line 836 after `get_next_ioapic_sbdf_index()`, returning `0` aborts `parse_ivhd_block` and fails AMD IOMMU initialization.
- `parse_ivrs_table` (lines 1129-1153): when `idx == MAX_IO_APICS` and `!amd_iommu_perdev_intremap`, the error path fails to skip the rest of the loop body (`continue` missing), reading and writing `ioapic_sbdf[MAX_IO_APICS]`.
- `parse_ivmd_param` (lines 1367-1435): returning `-EINVAL` mid-parameter leaves earlier parsed entries in `user_ivmds[0..nr_ivmd-1]`.

Leads produced: `X44-0152-02`

## g. Hypercall continuations and preemption

Checked:
- All 37 functions in `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436` for hypercall entry points, `hypercall_create_continuation`, and guest-controlled iteration counts.
- None present; all loops run once at boot over firmware ACPI tables, BDF ranges (`<= 65536`), `nr_ioapics` (`<= MAX_IO_APICS`), or `user_ivmds` (`<= 8`).

Leads produced: none

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths

Checked:
- `ASSERT(ivrs_mappings != NULL)` (`add_ivrs_mapping_entry:63`): callers run only after `amd_iommu_prepare_one()` calls `alloc_ivrs_mappings(iommu->sbdf.seg)` (`iommu_init.c:1356`).
- `panic("No memory for shared IRT\n")` (`add_ivrs_mapping_entry:86`) and `panic("No memory for %pp's IRT\n")` (`add_ivrs_mapping_entry:97`): boot-time OOM only.
- `ASSERT_UNREACHABLE()` (`parse_ivhd_device_special:869`): enum `hpet_sbdf.init` has only `HPET_NONE`, `HPET_CMDL`, `HPET_IVHD`.
- `BUG_ON(!table)` (`parse_ivrs_table:1082`): called only via `acpi_table_parse(ACPI_SIG_IVRS, parse_ivrs_table)` with a non-NULL ACPI table pointer.
- None of these paths are reachable by a guest, stub domain, or driver domain because `iommu_acpi.init.o` is freed after boot.

Leads produced: none

## i. Uninitialised data copied to a guest

Checked:
- All 37 functions in `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436`. No data is copied to guest memory.
- Internal allocations checked: `xmalloc(struct ivrs_unity_map)` (`reserve_unity_map_for_device:185`) initializes every member (`read`, `write`, `global`, `addr`, `length`, `next` at lines 189-194); `xmalloc_array(u16, nr_ioapic_entries[apic])` (`parse_ivhd_device_special:830`, `parse_ivrs_table:1144`) is immediately `memset` to `-1` (lines 838, 1147); stack `struct acpi_ivrs_memory ivmd` (`add_one_extra_ivmd:1059`) uses a designated initializer zero-filling all remaining fields.

Leads produced: none

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPU state

Checked:
- No 32-bit compat handlers and no vCPU state accesses in `iommu_acpi.c`.
- Checked downstream PV vs HVM/PVH propagation of IVMD unity-map permissions set in `parse_ivmd_block` (lines 415-419): both PV dom0 (`!paging_mode_translate(d)` in `xen/arch/x86/mm/physmap.c:70-76`) and HVM/PVH driver domains (`paging_mode_translate(d)` in `physmap.c:79` -> `p2m_add_identity_entry` in `p2m.c:1245` -> `p2m_get_iommu_flags` in `asm/p2m.h:1025`) translate `unity_map->read` to `IOMMUF_readable` (`pte.ir`) and `unity_map->write` to `IOMMUF_writable` (`pte.iw`), so the `ACPI_IVMD_READ`/`ACPI_IVMD_WRITE` swap in `parse_ivmd_block:417-418` inverts AMD IOMMU DMA permissions for both PV dom0 and HVM/PVH driver domains.

Leads produced: `X44-0152-01`

## k. XSM checks for stub domains and driver domains

Checked:
- All 37 functions and all 4 externally visible symbols in `xen/drivers/passthrough/amd/iommu_acpi.c:1-1436`.
- None are hypercall, domctl, sysctl, or physdevop entry points; all run before dom0 creation during Xen boot.

Leads produced: none

## l. Chunk's own XSA history (`XSA-36`, `XSA-378`)

Checked:
- **XSA-36 (`94d4a1119d93`)**: Added IO-APIC IVRS consistency checks in `parse_ivhd_device_special` (lines 775-848) and `parse_ivrs_table` (lines 1121-1162), and per-device interrupt remapping tables (`amd_iommu_perdev_intremap`, default `true` in `iommu_init.c:38`). Re-checking the fixed sites showed that a subsequent refactor (`f948ce4371cd`, Dec 2016) replaced direct `IO_APIC_ID(apic)` indexing with `idx = ioapic_id_to_index(IO_APIC_ID(apic))` returning sentinel `MAX_IO_APICS`, leaving a missing `continue` on the `!amd_iommu_perdev_intremap` path in `parse_ivrs_table:1129-1145`.
- **XSA-378 (`b02c5c889824`, `34750a3eb022`, `8ea80530cd0d`, `ed6c77ebf0c1`)**: Fixed non-adjacent exclusion range merging in `reserve_iommu_exclusion_range` (lines 122-145), unity map overlap/permission merging in `reserve_unity_map_for_device` (lines 147-201), unity-region RAM validation via `iommu_unity_region_ok` in `parse_ivmd_block` (lines 409-411), and error propagation. Re-checking the fixed sites in `parse_ivmd_block` showed that lines 417-418 (directly beneath the XSA-378 check and touched by XSA-378 commit `8ea80530cd0d`) still swapped `ACPI_IVMD_READ` (bit 1, IR) into `iw` and `ACPI_IVMD_WRITE` (bit 2, IW) into `ir`, inverting unity-map read/write permissions for firmware-declared RO or WO IVMD regions. Also checked `reserve_iommu_exclusion_range`: contiguous per-device exclusion ranges on the same IOMMU still share the single hardware exclusion register with `dte_allow_exclusion = true`, and `iommu_map.c:740-747` reports the combined `[exclusion_base, exclusion_limit]` as RDM for each such device.

Leads produced: `X44-0152-01`, `X44-0152-02`
