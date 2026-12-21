# Bug-Class Checklist — X44-0151 (`xen/drivers/passthrough/amd/iommu.h:1-377`)

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound

- Checked macro constant `DMA_32BIT_MASK` (`xen/drivers/passthrough/amd/iommu.h:156`, `0x00000000ffffffffULL`) and structure width fields in `struct table_struct` (`iommu.h:54-58`) and `struct ring_buffer` (`iommu.h:60-66`, `uint32_t tail, head, size`), comparing against maximum ring sizes in `xen/drivers/passthrough/amd/iommu_init.c:999-1046` (`BUILD_BUG_ON(CONFIG_NR_CPUS * 2 >= IOMMU_CMD_BUFFER_MAX_ENTRIES)` at `iommu_init.c:1021`).
- Checked `get_field_from_reg_u32` (`iommu.h:298-303`): unsigned `u32` mask and right-shift `(reg_value & mask) >> shift`. Checked all three call sites (`iommu_detect.c:49` shift 16, `iommu_init.c:543` shift 28, `iommu.h:354` shift 0). At `iommu_init.c:543-548`, checked `event_str[code - 1]` indexing and verified `iommu_read_log` (`iommu_init.c:317-336`) waits on `code == 0` and exits before calling `parse_event_log_entry`.
- Checked `set_field_in_reg_u32` (`iommu.h:305-313`): unsigned `u32` left-shift and mask `(field << shift) & mask`. Checked every caller in `iommu.h:360,367,373`, `iommu_cmd.c:132-271`, and `iommu_init.c:83-244`, and every `*_MASK` / `*_SHIFT` constant in `iommu-defs.h` (all shifts in `0..28`). Note out-of-chunk caller `invalidate_iotlb_pages` (`iommu_cmd.c:213-215`, chunk `X44-0153`), which passes `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` (`1`) instead of `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT` (`0`) for the `shift` parameter when `ats_enabled` is true.
- Checked `region_to_pages` (`iommu.h:315-318`): `PAGE_ALIGN(addr + size)` has no addition-wrap check, and verified across `trees/r44/` that `region_to_pages` has zero callers anywhere in the tree.
- Checked `amd_iommu_get_paging_mode` (`iommu.h:320-334`): checked `PTE_PER_TABLE_ALIGN(max_frames)` (`iommu-defs.h:32-33`), `int level` increment against `unsigned int amd_iommu_max_paging_mode` (`iommu.h:286,329`), and inputs from all three callers (`iommu_acpi.c:153`, `iommu_acpi.c:400`, `pci_amd_iommu.c:371-372` with `domain_max_paddr_bits(d)` at `xen/arch/x86/domain.c:2674-2693`).
- Checked `iommu_has_cap` (`iommu.h:346-349`): unsigned `1u << bit` against all four call sites (`iommu_detect.c:65` bit 27, `iommu_init.c:57` bit 25, `iommu_cmd.c:300` bit 24, `pci_amd_iommu.c:123` bit 24).
- Checked `iommu_get_devid_from_cmd` (`iommu.h:352-356`), `iommu_set_devid_to_cmd` (`iommu.h:358-362`), `iommu_set_addr_lo_to_reg` (`iommu.h:365-369`), and `iommu_set_addr_hi_to_reg` (`iommu.h:371-375`): checked `uint16_t` / `uint32_t` parameter widths against `IOMMU_CMD_DEVICE_ID_MASK` (`0x0000FFFFU`), `IOMMU_REG_BASE_ADDR_LOW_MASK` (`0xFFFFF000U`, shift 12), and `IOMMU_REG_BASE_ADDR_HIGH_MASK` (`0x000FFFFFU`, shift 0) in `iommu-defs.h:481-487`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

- Checked `iommu.h:1-377` for array declarations and subscripting (`data[4]` in `event_entry_t`, `ppr_entry_t`, `cmd_entry_t` at `iommu.h:39-52`; `ioapic_sbdf[MAX_IO_APICS]` at `iommu.h:264-269`). None of the macros or 11 inline functions in `iommu.h` performs an array lookup.
- Checked downstream use of values returned by `get_field_from_reg_u32` (`iommu_init.c:543-548`, hardware IOMMU event code indexing `event_str`) and `iommu_get_devid_from_cmd` (`iommu_init.c:633-638`, passed to linked-list lookup `pci_get_real_pdev()` under `pcidevs_lock()`).
- Leads produced: none.

## c. Guest memory read twice (double fetch), or unchecked `copy_from_guest` / `copy_to_guest` / `__copy_*` / `guest_handle_okay`

- Checked `iommu.h:1-377` for guest handles, guest copy helpers, and pointer dereferences (`*reg` at `iommu.h:310-311,360,367,373`; `iommu->cap.header` at `iommu.h:348`; `void *table` at `iommu.h:341-344`). All pointers reference hypervisor stack variables or Xenheap allocations.
- Checked `iommu_read_log` (`iommu_init.c:313-342`), `parse_event_log_entry` (`iommu_init.c:543`), and `parse_ppr_log_entry` (`iommu_init.c:633`): `event_log.buffer` and `ppr_log.buffer` are Xenheap ring buffers populated by the physical AMD IOMMU hardware and unmapped from domains (`pci_amd_iommu.c:395-399`, `iommu_init.c:969-1046`).
- Leads produced: none.

## d. Locking: missing lock, wrong order, lock dropped while state reused, RCU, vCPU/domain teardown races, use-after-free

- Checked lock fields declared in `struct ring_buffer` (`iommu.h:61`), `struct amd_iommu` (`iommu.h:78`), and `struct ivrs_mappings` (`iommu.h:135`).
- Checked `iommu_found()` (`iommu.h:35`) and `for_each_amd_iommu` (`iommu.h:152-154`): `amd_iommu_head` is populated during `__init` boot before guest creation and is not modified after boot initialization.
- Checked `iommu_has_cap` (`iommu.h:346-349`): reads `iommu->cap.header`, written once during `__init` in `get_iommu_capabilities` (`iommu_detect.c:48`) and immutable thereafter, including when reached during driver-domain teardown (`pci_release_devices` -> `reassign_device` -> `amd_iommu_setup_domain_device` -> `use_ats` at `pci_amd_iommu.c:123`).
- Checked `__alloc_amd_iommu_tables` (`iommu.h:336-339`) and `__free_amd_iommu_tables` (`iommu.h:341-344`): wrap `alloc_xenheap_pages` / `free_xenheap_pages` and are called from `__init` boot paths or under `pcidevs_lock()` in `pci_add_device` / `pci_remove_device` (`xen/drivers/passthrough/pci.c:689,849`).
- Checked bitfield helpers (`iommu.h:298-313,352-375`): operate only on caller-owned stack `u32` variables.
- Leads produced: none.

## e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, grant map counts

- Checked `iommu.h:1-377`: no page, domain, RCU, or grant reference operations appear in this file.
- Checked allocation/free pairing around `__alloc_amd_iommu_tables` and `__free_amd_iommu_tables` in `iommu_intr.c:566-638` (`amd_iommu_alloc_intremap_table` frees `tb` on `xzalloc_array` failure at `iommu_intr.c:632`; `amd_iommu_free_intremap_table` clears `*tblp` and phantom-function aliases at `iommu_intr.c:580-604`) and `iommu_init.c:955-987`.
- Leads produced: none.

## f. Error paths that leave state half-updated

- Checked `set_field_in_reg_u32` (`iommu.h:305-313`): updates local `reg_value` completely before writing `*reg` once at `iommu.h:311`.
- Checked `amd_iommu_get_paging_mode` (`iommu.h:320-334`): pure computation returning `-ENOMEM` when `++level > amd_iommu_max_paging_mode`; checked all three callers (`iommu_acpi.c:153-156`, `iommu_acpi.c:400`, `pci_amd_iommu.c:371-375`) to confirm negative returns abort before mutating state.
- Checked `__alloc_amd_iommu_tables` (`iommu.h:336-339`): both callers (`iommu_init.c:975-981`, `iommu_intr.c:622-635`) check `NULL` before continuing.
- Leads produced: none.

## g. Hypercall continuations and preemption: guest-controlled counters, progress, unbounded work without preemption

- Checked the sole loop in `iommu.h:1-377`: `while ( max_frames > PTE_PER_TABLE_SIZE )` in `amd_iommu_get_paging_mode` (`iommu.h:326-331`). Each step shifts `max_frames` right by `PTE_PER_TABLE_SHIFT` (`9`) and increments `level` up to `amd_iommu_max_paging_mode` (`<= IOMMU_MAX_PT_LEVELS` = `6`, `iommu-defs.h:109`), bounding execution to at most 6 iterations.
- Checked `for_each_amd_iommu` (`iommu.h:152-154`): iterates over physical host IOMMU descriptors.
- Leads produced: none.

## h. Checks that exist only as `ASSERT()`, and `BUG()`, `BUG_ON()`, `domain_crash()` or `panic()` paths a guest can reach

- Checked `iommu.h:1-377` with `# CONFIG_DEBUG is not set` (`trees/r44/xen/.config`): no `ASSERT()`, `BUG()`, `domain_crash()`, or `panic()` calls appear in `iommu.h`.
- Checked `BUG_ON(!max_frames)` in `amd_iommu_get_paging_mode` (`iommu.h:324`) across all three callers: `iommu_acpi.c:153` and `iommu_acpi.c:400` are `__init` boot-only ACPI IVMD parsers; `amd_iommu_domain_init` (`pci_amd_iommu.c:371-372`) passes `1UL << (domain_max_paddr_bits(d) - PAGE_SHIFT)` (`2^24..2^40`, non-zero) and runs only during boot or dom0-only `XEN_DOMCTL_createdomain`.
- Checked logging macros `AMD_IOMMU_ERROR` and `AMD_IOMMU_WARN` (`iommu.h:158-162`) and their call sites across `xen/drivers/passthrough/amd/`.
- Leads produced: none.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)

- Checked every struct and typedef in `iommu.h:39-136,264-283` and return values of `iommu.h:298-375`: all types and helpers are internal to Xen's AMD-Vi driver and none is copied out to guest memory.
- Leads produced: none.

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs

- Checked `iommu.h:1-377` and entry paths from PVH AppVMs, HVM driver domains (`sys-net`/`sys-usb`), and PV64 stub domains into `get_field_from_reg_u32`, `set_field_in_reg_u32`, `iommu_has_cap`, and `iommu_get_devid_from_cmd`: no compat ABI types or vCPU state accesses are involved, and all inputs are normalized 32-bit hardware/command register words or constant capability bit positions.
- Leads produced: none.

## k. XSM: privileged operation that a stub domain or driver domain reaches without the right `xsm_*` check

- Checked XSM hooks in `xen/include/xsm/dummy.h` (`# CONFIG_XSM is not set` in `trees/r44/xen/.config`) for all runtime callers of `amd_iommu_get_paging_mode`, `__alloc_amd_iommu_tables`, `__free_amd_iommu_tables`, `iommu_set_addr_lo_to_reg`, and `iommu_set_addr_hi_to_reg`:
  - `XEN_DOMCTL_createdomain` -> `xsm_domctl(XSM_PRIV, ...)` (`xen/include/xsm/dummy.h:97-100`, `is_control_domain` / dom0 only).
  - `pci_add_device` -> `xsm_resource_plug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:683`, dom0 only).
  - `pci_remove_device` -> `xsm_resource_unplug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:840`, dom0 only).
  - `XENPF_enter_acpi_sleep` (`amd_iommu_resume` -> `enable_iommu`) -> `xsm_platform_op(XSM_PRIV)` (dom0 only).
- Checked stub-domain `XSM_DM_PRIV` paths (pirq/MSI binding for `src->target == target`) that reach `set_field_in_reg_u32` via `invalidate_interrupt_table` (`iommu_cmd.c:249-263`).
- Leads produced: none.

## l. The chunk's own XSA history: same class of bug or incomplete fix

- Checked all six XSAs listed in `xsa-history.tsv` for `xen/drivers/passthrough/amd/iommu.h`:
  - `XSA-36` (`94d4a1119d93`): legacy `amd-iommu-proto.h` prototype change for IRTE cleanup and IVRS IO-APIC validation; declarations in `iommu.h:246-274` match current `ioapic_sbdf` usage.
  - `XSA-207` (`8709b10c7f66`): added `amd_iommu_alloc_root` prototype (`iommu.h:201`, marked `__must_check`) for on-demand root table allocation.
  - `XSA-378` (`34750a3eb022`): replaced merged unity-map fields with `struct ivrs_unity_map` linked list (`iommu.h:111-118,130`); intact in `trees/r44/`.
  - `XSA-400` (`1fa6e9aa3623`): updated `amd_iommu_set_root_page_table` signature and `SET_ROOT_*` flags (`iommu.h:221-227`) for direct DTE reassignment; intact in `trees/r44/`.
  - `XSA-442` (`5fc98b97084a`): added `domid_t domid` to `amd_iommu_flush_device` (`iommu.h:237-238`) so DTE flushes also invalidate IOMMU page translations; intact in `trees/r44/`.
  - `XSA-524` (`d7378932b1fc`, plus `ab77da87e9`): compared `trees/r44/xen/drivers/passthrough/amd/iommu.h:54-58` against `trees/r43/xen/drivers/passthrough/amd/iommu.h:54-57` (patched by `release4.3` Patch `0503`) and upstream `repos/xen`. `trees/r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`, Xen 4.22.0-1) does not carry the XSA-524 backport, so `struct table_struct` at `iommu.h:57` still has `unsigned long alloc_size;` and `iommu_init.c:83,950,1092,1258` lacks the spare DTE allocation and `.v = true, .rsvd = 3` prefill. The missing backport on `qubes-vmm-xen` `main` is already recorded in `EXP-U16/finding-01`, and the unpatched allocation/setup logic resides in `iommu_init.c` rather than in `iommu.h`.
- Leads produced: none.
