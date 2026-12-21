# Bug-Class Checklist - X43-0049 (`xen/drivers/passthrough/amd/iommu.h:1-375`, tree `r43`)

## a. Sizes, counts, and indices from a guest
- Checked all 11 inline functions (`iommu.h:296-373`) and all structure/macro definitions (`iommu.h:35-288`):
  - `get_field_from_reg_u32` (`iommu.h:296-301`): unsigned `u32` mask and logical right shift `(reg_value & mask) >> shift`. Checked all three callers in `r43`: `get_iommu_capabilities` (`iommu_detect.c:49`, `PCI_CAP_TYPE_MASK`/`PCI_CAP_TYPE_SHIFT` = 16 at `iommu-defs.h:45-46`), `parse_event_log_entry` (`iommu_init.c:557`, `IOMMU_EVENT_CODE_MASK`/`IOMMU_EVENT_CODE_SHIFT` = 28 at `iommu-defs.h:243-244`), and `iommu_get_devid_from_cmd` (`iommu.h:352`, `IOMMU_CMD_DEVICE_ID_MASK`/`IOMMU_CMD_DEVICE_ID_SHIFT` = 0 at `iommu-defs.h:481-482`). Every shift is a compile-time constant `< 32`.
  - `set_field_in_reg_u32` (`iommu.h:303-311`): unsigned `u32` mask and left shift `(field << shift) & mask`. Checked all 30 call sites across `iommu_cmd.c:132-271`, `iommu_init.c:95-257`, and `iommu.h:358,365,371` against `iommu-defs.h:83-487`. Every `shift` is a compile-time constant in `{0, 1, 12, 16, 24, 28}` (`< 32`). For guest-supplied `dfn` in `invalidate_iommu_pages` (`iommu_cmd.c:129-154`), `addr_lo >> PAGE_SHIFT` with mask `0xFFFFF000U`/shift `12` and `addr_hi` with mask `0xFFFFFFFFU`/shift `0` preserve all 52 bits `[63:12]` without truncation. Noted an out-of-chunk caller bug at `iommu_cmd.c:213-215` (`invalidate_iotlb_pages`, only active under non-default `ats=1`), where the caller passes `IOMMU_INV_IOTLB_PAGES_S_FLAG_MASK` (`1`) instead of `IOMMU_INV_IOTLB_PAGES_S_FLAG_SHIFT` (`0`) as `shift`.
  - `region_to_pages` (`iommu.h:313-316`): checked `(PAGE_ALIGN(addr + size) - (addr & PAGE_MASK)) >> PAGE_SHIFT` for `addr + size` / `PAGE_ALIGN` wraparound; confirmed via `xenidx.py callers` and `grep -rn` across `r43` that it has zero callers and is omitted from `xen-syms` (`built=no`).
  - `amd_iommu_get_paging_mode` (`iommu.h:318-332`): checked `PTE_PER_TABLE_ALIGN(max_frames)` (`iommu-defs.h:29-33`, `((entries + 511) & ~511)`) and `++level > amd_iommu_max_paging_mode` (`int` vs `unsigned int`, `iommu.h:284,327`, bounded by `IOMMU_MAX_PT_LEVELS = 6` at `iommu-defs.h:109`). Checked all three callers: `parse_ivmd_block` (`iommu_acpi.c:400`, `__init`, `PFN_UP(...)` <= `~0UL >> 12`), `reserve_unity_map_for_device` (`iommu_acpi.c:153`, `__init`, `PFN_UP(...)`), and `amd_iommu_domain_init` (`pci_amd_iommu.c:372`, boot or dom0 `XEN_DOMCTL_createdomain`, passing `1UL << (domain_max_paddr_bits(d) - PAGE_SHIFT)` where `domain_max_paddr_bits` at `xen/arch/x86/domain.c:2608-2627` is in `[36, 52]`, yielding `[1UL<<24, 1UL<<40]`).
  - `__alloc_amd_iommu_tables` (`iommu.h:334-337`) and `__free_amd_iommu_tables` (`iommu.h:339-342`): checked `unsigned int order` passed from `iommu_init.c:988,1005` (`get_order_from_bytes`) and `iommu_intr.c:602,622,632` (`get_order_from_bytes` / `intremap_page_order`).
  - `iommu_has_cap` (`iommu.h:344-347`): checked `1u << bit` across all four call sites (`iommu_detect.c:65` bit 27, `iommu_init.c:69` bit 25, `iommu_cmd.c:300` bit 24, `pci_amd_iommu.c:123` bit 24; `iommu-defs.h:50,52,55`).
  - `iommu_get_devid_from_cmd` (`iommu.h:350-354`), `iommu_set_devid_to_cmd` (`iommu.h:356-360`), `iommu_set_addr_lo_to_reg` (`iommu.h:363-367`), and `iommu_set_addr_hi_to_reg` (`iommu.h:369-373`): checked parameter widths (`uint16_t`/`uint32_t`) against `IOMMU_CMD_DEVICE_ID_MASK` (`0x0000FFFFU`, shift `0`), `IOMMU_REG_BASE_ADDR_LOW_MASK` (`0xFFFFF000U`, shift `12`), and `IOMMU_REG_BASE_ADDR_HIGH_MASK` (`0x000FFFFFU`, shift `0`, covering 52-bit physical addresses `[51:32]`) at `iommu-defs.h:481-487`.
  - Struct widths: checked `struct table_struct.entries` (`unsigned long`, `iommu.h:56`), `struct ring_buffer` `head`/`tail`/`size` (`uint32_t`, `iommu.h:62-64`, compared against `iommu_init.c:1029,1051-1054`), `struct ivrs_unity_map` `addr`/`length` (`iommu.h:114-115`), and `DMA_32BIT_MASK` (`iommu.h:155`).
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked lines `1-375` of `iommu.h`: no array subscripting occurs inside any function or macro in `iommu.h` (lines `41, 46, 51, 268` are structure/extern array declarations only).
- Checked downstream use of values returned by the guest-reachable extractors: `parse_event_log_entry` (`iommu_init.c:557-562`, guarded against `code == 0` by `iommu_read_log` at `iommu_init.c:339-351`) and `parse_ppr_log_entry` (`iommu_init.c:647-652`, passed to linked-list lookup `pci_get_real_pdev`).
- Leads: none.

## c. Guest memory double-fetch and unchecked guest handles
- Checked lines `1-375` of `iommu.h`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`, or guest pointer dereferences exist anywhere in `iommu.h`. All inline helpers operate on scalar parameters, caller stack `uint32_t *` pointers, `const struct amd_iommu *`, or Xen heap pointers.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked lines `1-375` of `iommu.h`:
  - No function in `iommu.h` acquires or drops a spinlock or RCU lock.
  - `iommu_has_cap` (`iommu.h:344-347`) reads `iommu->cap.header`, which is written once at boot (`get_iommu_capabilities`, `iommu_detect.c:48`) and never mutated at runtime, including when called during driver-domain teardown (`pci_release_devices` -> `reassign_device` -> `amd_iommu_setup_domain_device` -> `use_ats` at `pci_amd_iommu.c:123`).
  - `set_field_in_reg_u32` (`iommu.h:303-311`) and `iommu_set_addr_{lo,hi}_to_reg` (`iommu.h:363-373`) write only through caller-local `&entry` stack pointers across all call sites.
  - Checked bitfield members in `struct ivrs_mappings` (`iommu.h:121-126`: `valid:1`, `dte_allow_exclusion:1`, `block_ats:1`, `device_flags`): grepped all assignments in `xen/drivers/passthrough/amd/` and confirmed every write occurs exclusively inside `__init` functions (`iommu_acpi.c:69-70,103,273-274`).
  - Checked `__free_amd_iommu_tables` (`iommu.h:339-342`) callers (`iommu_init.c:988`, `iommu_intr.c:602,632`): callers check non-NULL, clear pointers after freeing (`iommu_intr.c:603`, `iommu_init.c:994`), and run only at boot or dom0 `pci_add_device`/`pci_remove_device`.
- Leads: none.

## e. Reference counts
- Checked lines `1-375` of `iommu.h`: no `get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`/`rcu_unlock_domain`, or grant map reference-count operations appear in `iommu.h`.
- Checked pairing of `__alloc_amd_iommu_tables` (`iommu.h:334-337`) and `__free_amd_iommu_tables` (`iommu.h:339-342`): raw xenheap allocations paired in `allocate_buffer`/`deallocate_buffer` (`iommu_init.c:988,1005`) and `amd_iommu_alloc_intremap_table`/`amd_iommu_free_intremap_table` (`iommu_intr.c:602,622,632`).
- Leads: none.

## f. Error paths leaving state half-updated
- Checked all 11 functions in `iommu.h:296-373`:
  - `amd_iommu_get_paging_mode` (`iommu.h:318-332`) returns `-ENOMEM` without modifying any external state; all three callers (`iommu_acpi.c:155,400`, `pci_amd_iommu.c:375`) check `< 0` before updating state.
  - `__alloc_amd_iommu_tables` (`iommu.h:334-337`) returns `NULL` on allocation failure without mutating state; both callers (`iommu_init.c:1007`, `iommu_intr.c:623`) check `NULL`.
  - `set_field_in_reg_u32` (`iommu.h:303-311`) computes the complete `reg_value` in a local variable before storing once to `*reg` if non-NULL.
  - The remaining functions have no error paths.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked lines `1-375` of `iommu.h`: no hypercall continuation logic exists in `iommu.h`.
- Checked the only loop in the file: `while ( max_frames > PTE_PER_TABLE_SIZE )` in `amd_iommu_get_paging_mode` (`iommu.h:324-329`). Each iteration right-shifts `max_frames` by `9` and increments `level` until `++level > amd_iommu_max_paging_mode` (`<= 6`), bounding the loop to at most 6 iterations.
- Checked `for_each_amd_iommu` macro (`iommu.h:151-153`): traverses the small boot-populated hardware `amd_iommu_head` list.
- Leads: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked lines `1-375` of `iommu.h` for `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, and `panic`:
  - No `ASSERT()`, `BUG()`, `domain_crash()`, or `panic()` appears in `iommu.h`.
  - One `BUG_ON(!max_frames)` appears at `iommu.h:322` in `amd_iommu_get_paging_mode`. Traced all callers: `iommu_acpi.c:153,400` (`__init` boot-only ACPI IVRS parsing) and `amd_iommu_domain_init` (`pci_amd_iommu.c:372`, dom0-only `XEN_DOMCTL_createdomain` passing `1UL << (domain_max_paddr_bits(d) - PAGE_SHIFT)` which is strictly non-zero).
  - Checked `AMD_IOMMU_ERROR`/`AMD_IOMMU_WARN` macros (`iommu.h:157-161`): formatting wrappers around `printk(XENLOG_ERR/WARNING ...)`; runtime uses in `iommu_map.c` (`331,366,445,455,524`), `iommu_cmd.c` (`295`), `iommu_init.c` (`393,764`), `iommu_intr.c` (`343`), and `pci_amd_iommu.c` (`244,474,595,639,672,685`) are outside this chunk and correspond to OOM, hardware/table error, or dom0 PCI-admin paths.
- Leads: none.

## i. Uninitialized data copied to a guest
- Checked lines `1-375` of `iommu.h`: no function copies any data or structure to a guest.
- Checked `__alloc_amd_iommu_tables` (`iommu.h:334-337`): returns unzeroed xenheap memory from `alloc_xenheap_pages(order, 0)`; verified callers zero or fully initialize every entry (`iommu_init.c:1013-1014,1287-1301`, `iommu_intr.c:629`), and none of these IOMMU hardware tables are exposed to guests.
- Leads: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs' state
- Verified `# CONFIG_PV32 is not set` in `/srv/lanes/xenwave/trees/r43/xen/.config`.
- Checked lines `1-375` of `iommu.h`: no compat translation helpers, no `struct vcpu` accesses, and no PV/HVM/PVH mode-specific branches exist in `iommu.h`. The only mode-dependent caller input is `domain_max_paddr_bits(d)` in `amd_iommu_domain_init` (`pci_amd_iommu.c:373`, `xen/arch/x86/domain.c:2608-2627`), which caps external-paging domains (HVM/PVH) to 48 bits and PV domains to host `paddr_bits` (<= 52); both produce valid non-zero powers of two in dom0-only domain creation.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Verified `# CONFIG_XSM is not set` in `/srv/lanes/xenwave/trees/r43/xen/.config` (dummy XSM policy in `xen/include/xsm/dummy.h`).
- Checked XSM enforcement on every caller of privileged helpers in `iommu.h`:
  - `amd_iommu_get_paging_mode` (`iommu.h:318`): `XEN_DOMCTL_createdomain` gated by `xsm_domctl(XSM_OTHER, d, op)` -> `XSM_PRIV` (`xen/common/domctl.c:568`, `xen/include/xsm/dummy.h:170-171`).
  - `__alloc_amd_iommu_tables` (`iommu.h:334`): `pci_add_device` gated by `xsm_resource_plug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:680`, `xen/include/xsm/dummy.h:398-403`).
  - `__free_amd_iommu_tables` (`iommu.h:339`): `pci_add_device` / `pci_remove_device` gated by `xsm_resource_plug_pci` / `xsm_resource_unplug_pci(XSM_PRIV, ...)` (`xen/drivers/passthrough/pci.c:680,850`, `xen/include/xsm/dummy.h:398-409`).
  - `iommu_set_addr_lo_to_reg` (`iommu.h:363`) and `iommu_set_addr_hi_to_reg` (`iommu.h:369`): S3 resume via `XENPF_enter_acpi_sleep` gated by `xsm_platform_op(XSM_PRIV, op->cmd)` (`xen/arch/x86/platform_hypercall.c:229`).
- Checked stub-domain and driver-domain paths into `get_field_from_reg_u32`, `set_field_in_reg_u32`, `iommu_has_cap`, and `iommu_get_devid_from_cmd`: all are stateless bitfield helpers invoked beneath already-authorized IOMMU flush, interrupt-remapping update, teardown, or IOMMU hardware interrupt handlers.
- Leads: none.

## l. Chunk's own XSA history
- Checked all six XSA fix commits recorded in `xsa-history.tsv` for `xen/drivers/passthrough/amd/iommu.h` against `/srv/qubes-lab/repos/xen` and `trees/r43`:
  - `XSA-36` (`94d4a1119d93`): prototype addition only (implementation in `iommu_intr.c`/`iommu_acpi.c`).
  - `XSA-207` (`8709b10c7f66`): `amd_iommu_alloc_root` prototype addition only (implementation in `iommu_map.c`/`pci_amd_iommu.c`).
  - `XSA-378` (`34750a3eb022`): added `struct ivrs_unity_map` (`iommu.h:110-117`) and `ivrs_mappings.unity_map` (`iommu.h:129`); verified struct fields match `iommu_acpi.c` usage.
  - `XSA-400` (`1fa6e9aa3623`): added `SET_ROOT_VALID`, `SET_ROOT_WITH_UNITY_MAP`, and `__must_check int` return on `amd_iommu_set_root_page_table` (`iommu.h:220-226`).
  - `XSA-442` (`5fc98b97084a`): added `domid_t domid` argument to `amd_iommu_flush_device` (`iommu.h:236-237`).
  - `XSA-524` (`d7378932b1fc`, applied in `r43` as Qubes `release4.3` Patch `0503`): dropped unused `alloc_size` from `struct table_struct` (`iommu.h:54-57`). Verified zero leftover references to `dev_table.alloc_size` in `trees/r43/xen/drivers/passthrough/amd/`, and verified `r43` already includes the follow-up `PFN_UP(iommu->dev_table.entries * IOMMU_DEV_TABLE_ENTRY_SIZE) - 1` correction at `iommu_init.c:95-96` as well as the spare-entry allocation and `.v = true, .rsvd = 3` prefill at `iommu_init.c:966-983,1297-1301`.
- Leads: none.
