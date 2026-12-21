# Bug-Class Checklist — X43-0038 (`xen/arch/x86/mm.c:1-1408`, tree `r43`)

Scope reviewed: `xen/arch/x86/mm.c:1-1408` (38 functions) in `r43` (Xen 4.19.6 + `qubes-vmm-xen` `release4.3` rel 9, `xen/.config` with `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_PV32` off, `CONFIG_PV_LINEAR_PT` off, `CONFIG_SHADOW_PAGING` off, `CONFIG_MEM_SHARING` off, `CONFIG_MEM_PAGING` off, `CONFIG_XSM` off, `CONFIG_DEBUG` off).

## Scope and Reachability Check (`scope.tsv`)

- `scope.tsv` lists `xen/arch/x86/mm.c` as class `G` with note: *"memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured"*.
- Checked against lines 1–1408:
  - Class `G` is accurate. HVM/PVH qubes reach `domain_get_maximum_gpfn` (via `XENMEM_maximum_gpfn`), `share_xen_page_with_guest` (via grant table growth / `XENOPROF_get_buffer`), `make_cr3` (via `hap_update_paging_modes`), `write_ptbase` (via `__context_switch`), `update_cr3` (via `paging_update_cr3`), `set_tlbflush_timestamp` (via `_put_page_type`), and `is_iomem_page` (via grant unmap/release). PV64 stub domains (`*-dm`) additionally reach all PV pagetable helpers (`get_page_from_l{1,2,3,4}e`, `get_page_and_type_from_mfn`, `get_l{2,3,4}_linear_pagetable`, `put_page_from_l{1,2,3,4}e`, `put_pt_page`, `promote_l1_table`, `new_guest_cr3`/`update_cr3`/`write_ptbase`).
  - Nuance on `XENMEM_access_op` in `scope.tsv`: `do_mem_access_op` (`xen/common/mem_access.c:55-56`) gates every sub-op on `vm_event_check_ring(d->vm_event_monitor)` and returns `-ENODEV` unless a monitor ring is configured, so under Qubes defaults even a stub domain targeting its HVM domain cannot reach the `domain_get_maximum_gpfn` checks at `mem_access.c:66,99`.
  - Nuance on `page_is_ram_type`: a driver domain (`sys-usb`) can indirectly enter `page_is_ram_type` via `subpage_mmio_write_emulate` -> `subpage_mmio_map_page` -> `ioremap` (`mm.c:5139,6331`) when `xhci-dbc` boot RO subpages are registered, though the MFN comes from boot-initialized `subpage_ro_ranges`, not from the guest.
  - Under Qubes 4.3 `libxl` (`0607-libxl-add-pcidevs-to-stubdomain-earlier.patch`), PCI-passthrough stub domains (`sys-net-dm`, `sys-usb-dm`) receive `xc_domain_iomem_permission`/`xc_domain_ioport_permission` for their target's PCI BARs (`tools/libs/light/libxl_dm.c:2494`, `libxl_pci.c:1459,1469`), which clears `rangeset_is_empty(d->iomem_caps)` / `ioport_caps` and allows `PAGE_CACHE_ATTRS` in `l1_disallow_mask(d)` (`mm.c:176-182`).

---

## Class-by-Class Audit

### a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `page_is_ram_type` (`mm.c:393-431`) and `page_get_ram_type` (`mm.c:433-474`): `pfn_to_paddr(mfn)` shifts left by 12 and `maddr + PAGE_SIZE` wraps on `mfn >= (1UL << 52) - 1`; checked every caller (`ioremap`, `ioremap_wc`, `offline_page`, `query_page_offline`, `mark_page_offline`, `iommu_unity_region_ok`, boot callers) — all pass trusted/boot/dom0-validated MFNs (`mfn_valid()` checked in `page_alloc.c:1623,1783`; `page_get_ram_type` is `__init`-caller only).
- Checked `domain_get_maximum_gpfn` (`mm.c:476-485`): PV path computes `(arch_get_max_pfn(d) ?: 1) - 1` so `max_pfn == 0` does not underflow; HVM/PVH path returns `p2m_get_hostp2m(d)->max_mapped_pfn`.
- Checked `share_xen_page_with_guest` (`mm.c:487-518`): `d->xenheap_pages++` (`unsigned int`) is bounded by `gt->max_grant_frames` / `xenoprof` buffer caps; no overflow.
- Checked `is_memory_hole` (`mm.c:782-802`): `entry->size == 0` skipped (`mm.c:792`) before `entry->addr + entry->size - 1`; callers are PVH hardware-domain / vPCI only.
- Checked `get_page_from_l1e` (`mm.c:852-1043`): `l1e_get_pfn(l1e)` masks with `PADDR_MASK` (40-bit PFN), `l1e_get_flags(l1e)` extracts 24-bit unsigned flags (`asm/x86_64/page.h:107-110`); `mfn_valid(_mfn(mfn))` checked at `mm.c:875` before dereferencing `page`; `flip` is a subset of `_PAGE_RW | PAGE_CACHE_ATTRS` (`0x09a`), always positive `int` matching caller `case _PAGE_RW ... _PAGE_RW | PAGE_CACHE_ATTRS:` (`mm.c:1348,2234`, `pv/ro-page-fault.c:168`).
- Checked `get_page_from_l{2,3,4}e` (`mm.c:1122-1188`): 40-bit PFN and 24-bit flags checked against `L2_DISALLOW_MASK`, `l3_disallow_mask(d)`, `L4_DISALLOW_MASK`.
- Checked `promote_l1_table` (`mm.c:1321-1370`): loop `0..L1_PAGETABLE_ENTRIES-1` (512 entries); failure rollback `while ( i-- > 0 )` (`mm.c:1365`) handles `i == 0` without underflow indexing and unwinds exact range `0..i-1`.
- Checked `put_data_pages` (`mm.c:1269-1281`): `count = 1 << (pt_shift - PAGE_SHIFT)` only invoked with `L2_PAGETABLE_SHIFT` (512) or `L3_PAGETABLE_SHIFT` (262144), and `_PAGE_PSE` is unreachable by non-dom0 PV domains.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all array indexing and shift operations across lines 1–1408:
  - `e820.map[i]` (`mm.c:306,398,438,790`): indexed by loop counter `0..e820.nr_map-1` over boot-time read-only `e820`, not guest-controlled.
  - `idle_pg_table[...]` / `l3tab[i]` (`mm.c:371-377`): `#ifndef NDEBUG` boot-only.
  - `XEN_MSR_PAT >> (8 * pte_flags_to_cacheattr(l1f))` (`mm.c:955`): `pte_flags_to_cacheattr(l1f)` (`asm/page.h:371-374`) masks strictly to 3 bits (`0..7`), used as a shift amount into compile-time constant `XEN_MSR_PAT`, not a memory/array lookup.
  - `pl1e[i]` (`mm.c:1330-1366`): indexed by loop counter `0..511` within the mapped 4 KiB L1 page.
  - `pl3e[3]` (`mm.c:1386`): constant index 3 in PV32-only `pae_xen_mappings_check`.
  - `mfn_to_page(_mfn(mfn))` (`mm.c:856,1063,1203`): `get_page_from_l1e` checks `mfn_valid(_mfn(mfn))` at `mm.c:875` before dereferencing `page`; `get_page_and_type_from_mfn` calls `get_page_from_mfn(mfn, d)` (`asm/mm.h:420`) which checks `mfn_valid(mfn)` before `get_page()`; `put_page_from_l1e` checks `is_iomem_page(_mfn(pfn))` (`mm.c:771` `mfn_valid`) before dereferencing `page`.
- Leads produced: none.

### c. Guest memory double fetch, use-after-check without private copy, and `copy_*_guest` / `guest_handle_okay`
- Checked lines 1–1408 for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and guest handle operations: none exist in this chunk.
- Checked direct reads of guest-writable memory in this chunk:
  - `domain_get_maximum_gpfn` (`mm.c:484`): single read of `d->shared_info->arch.max_pfn` via `arch_get_max_pfn(d)`.
  - `promote_l1_table` (`mm.c:1330-1366`): reads and modifies `pl1e[i]` in place via `__map_domain_page(page)`; checked whether the guest can concurrently mutate `pl1e[i]` — `_get_page_type` (`mm.c:2920-3071`) only invokes `validate_page` -> `promote_l1_table` after transitioning `type_info` from count 0 to validate-locked (`PGT_l1_page_table | 1`), flushing `d->dirty_cpumask` TLBs, and unmapping from the PV IOMMU, so no writable mapping or DMA access to `page` exists during `promote_l1_table` (except when a foreign PV domain retained a stale writable TLB entry via `X43-0038-02`).
  - `get_page_from_l{1,2,3,4}e` and `put_page_from_l{1,2,3,4}e`: receive PTEs by value (`l1_pgentry_t` .. `l4_pgentry_t`).
- Leads produced: none directly in class c (note interaction with `X43-0038-02` under class d/j).

### d. Locking, RCU, teardown races, atomicity, and stale TLB / use-after-free
- Checked `share_xen_page_with_guest` (`mm.c:487-518`): acquires `nrspin_lock(&d->page_alloc_lock)` (`mm.c:497`), orders `page_set_owner(page, d)` + `smp_wmb()` before updating `count_info`, and checks `!d->is_dying` (`mm.c:509`) before setting `PGC_allocated | 1` and linking `d->xenpage_list`. Callers (`grant_table.c`, `xenoprof.c`) hold `grant_write_lock` or `xenoprof_lock`.
- Checked `write_ptbase` (`mm.c:529-554`): clears `use_pv_cr3` and `xen_cr3` before `switch_cr3_cr4` serialization and clears `pv_cr3` after; `switch_cr3_cr4` runs with local IRQs disabled (`flushtlb.c:125`).
- Checked `set_tlbflush_timestamp` (`mm.c:581-592`): `page_set_tlbflush_timestamp` disables local IRQs around `tlbflush_clock` read and store (`flushtlb.h:46-48`); callers (`mm.c:2764,2858`) only stamp when type count reaches 0 and `linear_pt_count == 0`.
- Checked `get_page_from_l1e` (`mm.c:1006-1031`): when `l1e_owner != pg_owner` and `paging_mode_external(pg_owner)` is true (e.g. a PCI-passthrough PV64 stub domain mapping a page of its HVM target with `_PAGE_WC | _PAGE_RW`), `write` is `false` so `get_page_type(page, PGT_writable_page)` is skipped, yet line 1031 executes `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` without holding a type reference. This races with the non-atomic RMW `page->u.inuse.type_info |= PGT_validated;` in `_get_page_type()` (`mm.c:3123`) during the page's initial `0 -> PGT_writable_page` transition, which can silently overwrite and lose `PGT_non_coherent`.
- Checked `put_page_from_l1e` (`mm.c:1194-1244`): when `l1e_owner != pg_owner` and `!paging_mode_external(pg_owner)` (a PV64 domain implicitly unmapping or overwriting a writable foreign/grant L1 PTE to another PV64 domain's page via `mod_l1_entry`, `demote_l1_table`, `create_grant_pv_mapping`, `replace_grant_pv_mapping`, or `ptwr_emulated_update`), line 1241 calls `put_page_and_type(page)` immediately without flushing `l1e_owner`'s TLB. When `pg_owner` later promotes the page to `PGT_l1_page_table` or `PGT_seg_desc_page`, `_get_page_type()` (`mm.c:3051`) flushes only `pg_owner->dirty_cpumask`, leaving `l1e_owner` with a live writable TLB entry to a validated page table / descriptor table.
- Leads produced: `X43-0038-01`, `X43-0038-02`.

### e. Reference counts (`get_page`/`put_page`, type counts, domain refs, error paths)
- Checked `share_xen_page_with_guest` (`mm.c:511-515`): calls `get_knownalive_domain(d)` on `d->xenheap_pages` 0 -> 1, balanced by `free_domheap_pages` (`page_alloc.c:2510-2512`).
- Checked `get_page_from_l1e` (`mm.c:852-1043`):
  - `dom_io` path (`mm.c:878-884`): immediately releases the temporary ref via `if ( valid ) put_page(page);`.
  - Owner mismatch / `dom_cow` / `get_page_type` failure (`mm.c:988,998,1011` -> `could_not_pin:` `mm.c:1040-1041`): calls `put_page(page)` iff `real_pg_owner != NULL` (matches `page_get_owner_and_reference`).
  - Special-page cacheability rejection (`mm.c:1014-1022`): drops `put_page_type(page)` if `write`, then `put_page(page)`.
- Checked `get_page_and_type_from_mfn` (`mm.c:1059-1118`): acquires general ref via `get_page_from_mfn` only when `!partial_set`; on `_get_page_type` failure, retains general ref iff `partial_set`, `page == current->arch.old_guest_table`, or `retain_ref && rc == -ERESTART`, otherwise calls `put_page(page)` (`mm.c:1109-1115`). Verified against all callers (`get_page_from_l{2,3,4}e`, `promote_l{2,3,4}_table`, `mod_l{2,3,4}_entry`, `new_guest_cr3`, `do_mmuext_op`).
- Checked `put_page_from_l1e` (`mm.c:1194-1244`): skips `!_PAGE_PRESENT` and `is_iomem_page`; type-ref drop condition (`mm.c:1239-1240`) mirrors both `get_page_from_l1e` (`mm.c:1006-1007`) and `gnttab_host_mapping_get_page_type` (`asm/grant_table.h:66-67`), and `paging_mode_external(pg_owner)` is immutable across domain lifetime.
- Checked `put_pt_page` (`mm.c:1247-1267`): calls `put_page(pg)` only when `_put_page_type` returns 0 (`mm.c:1262-1263`), preserving the parent PTE's general ref on `-EINTR`/`-ERESTART`.
- Checked `promote_l1_table` (`mm.c:1321-1370`): error/L1TF unwind calls `put_page_from_l1e(pl1e[i], d)` for `i-1..0`; verified `adjust_guest_l1e` (`pv/mm.h:110-130`) never modifies `_PAGE_PRESENT`, `_PAGE_RW`, or the MFN, and `l1e_flip_flags` only runs on `dom_io`/MMIO entries.
- Leads produced: none (refcount arithmetic is balanced; the `put_page_from_l1e` defect `X43-0038-02` is the missing foreign TLB flush before dropping the type ref).

### f. Error paths that leave state half-updated
- Checked `share_xen_page_with_guest` (`mm.c:500-515`): if `d->is_dying`, `type_info` and `owner` are set while `count_info` remains `PGC_xen_heap` (count 0, no `PGC_allocated`) and the page is not linked on `d->xenpage_list`; verified `free_xenheap_pages` -> `mark_page_free` (`page_alloc.c:1424-1455`) clears owner and frees cleanly without expecting `count_info == 0` or `type_info == 0`.
- Checked `get_page_from_l1e` (`mm.c:1006-1022`): `set_bit(_PGT_non_coherent)` (`mm.c:1031`) runs after all error checks (`get_page_type` and `is_special_page`), so no failing call leaves `_PGT_non_coherent` set.
- Checked `promote_l1_table` (`mm.c:1330-1369`): on failure at slot `i`, earlier slots `0..i-1` may have had `l1e_flip_flags` / `adjust_guest_l1e` written back to the guest's unvalidated page, while all page/type references for `0..i-1` are rolled back and the page remains unvalidated (`type_info = 0` in `validate_page`); harmless to hypervisor state.
- Checked `put_pt_page` (`mm.c:1252-1258`): `PTF_defer` overwrites `current->arch.old_guest_table`, `old_guest_ptpg`, `old_guest_table_partial`; verified every `PTF_defer` caller (`mod_l{2,3,4}_entry` via `do_mmu_update`) runs `put_old_guest_table(curr)` at entry and breaks before the next entry whenever `curr->arch.old_guest_table` is non-NULL (`mm.c:4007,4063`).
- Leads produced: none.

### g. Hypercall continuations and preemption
- Checked preemption propagation in `get_page_and_type_from_mfn` (`mm.c:1059-1118`), `get_page_from_l{2,3,4}e` (`mm.c:1122-1188`), `put_pt_page` (`mm.c:1247-1267`), and `put_page_from_l{2,3,4}e` (`mm.c:1287-1319`):
  - `get_page_from_l3e` and `get_page_from_l4e` pass `PTF_preemptible` into `get_page_and_type_from_mfn`; `get_page_from_l2e` does not pass `PTF_preemptible` because `promote_l1_table` is O(512) bounded with no recursive pagetable validation.
  - `put_pt_page` passes `PTF_preemptible` to `_put_page_type` on the non-deferred (`demote_l{2,3,4}_table`) path and defers via `old_guest_table` on `PTF_defer` (`mod_l{2,3,4}_entry`).
  - `page_is_ram_type` / `page_get_ram_type` / `is_memory_hole` iterate over `e820.nr_map` (bounded boot table, `E820MAX`).
  - `promote_l1_table` iterates a fixed 512 entries (`L1_PAGETABLE_ENTRIES`).
- Leads produced: none.

### h. `ASSERT()`-only checks and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Inspected every `ASSERT`, `ASSERT_UNREACHABLE`, `BUG`, `BUG_ON`, `domain_crash`, `panic` in lines 1–1408:
  - `mm.c:209` (`init_frametable_chunk`): `__init` boot-only.
  - `mm.c:299` (`arch_init_memory` `BUG_ON`): `__init` boot-only.
  - `mm.c:363` (`arch_init_memory`): `#ifndef NDEBUG` boot-only.
  - `mm.c:490,506` (`share_xen_page_with_guest`): `ASSERT(d != dom_io)` and `ASSERT((page->count_info & ~PGC_xen_heap) == 0)` — callers pass newly allocated or verified-unreferenced xenheap pages and non-`dom_io` domains.
  - `mm.c:631,655,757,762` (linear PT): `CONFIG_PV_LINEAR_PT` is off; stubs unreachable.
  - `mm.c:776` (`is_iomem_page`): `ASSERT((page->count_info & PGC_count_mask) != 0)` — callers hold a ref on RAM pages and `dom_io` pages are permanently pinned to count >= 1 at boot.
  - `mm.c:864` (`get_page_from_l1e`): `if ( unlikely(!(l1f & _PAGE_PRESENT)) ) { ASSERT_UNREACHABLE(); return 0; }` — release build returns 0 safely; all callers already check `_PAGE_PRESENT`.
  - `mm.c:930` (`get_page_from_l1e`): `default: ASSERT_UNREACHABLE();` in `switch ( opt_mmio_relax )` — `parse_mmio_relax` constrains `opt_mmio_relax` to `{-1, 0, 1}` (upstream `a8a7426168` added a defensive `return -EILSEQ;` for MISRA C).
  - `mm.c:1113,1135,1254,1273,1349`: internal invariant `ASSERT()`s verified against all callers; none guard untrusted input.
  - `mm.c:1398,1399,1402` (`pae_xen_mappings_check` `BUG_ON`s): unreachable because `CONFIG_PV32` is disabled.
- Leads produced: none.

### i. Uninitialised data copied to a guest (padding, partial structures)
- Checked all functions in lines 1–1408: none copy structs to guest memory. `domain_get_maximum_gpfn` returns a scalar `unsigned long`; `promote_l1_table` only modifies existing guest PTE flag bits in place via `l1e_flip_flags` and `adjust_guest_l1e`.
- Leads produced: none.

### j. 32-bit compat translation; PV vs HVM vs PVH differences; state of other vCPUs
- Checked 32-bit PV (`CONFIG_PV32` is off in Qubes `xen/.config`): `is_pv_32bit_domain(d)` is compile-time false; `l3_disallow_mask(d)` always uses `base_disallow_mask`; `pae_xen_mappings_check` is unreachable.
- Checked `CONFIG_COMPAT=y` impact in lines 1–1408: `arch_get_max_pfn(d)` in `domain_get_maximum_gpfn` (`mm.c:484`, `asm/shared.h:10-16`) handles `has_32bit_shinfo(d)` properly for 32-bit HVM/PVH/PV guests (`is_hvm_domain(d)` takes the `hostp2m->max_mapped_pfn` branch anyway).
- Checked PV vs HVM/PVH and multi-vCPU interactions:
  - `get_page_from_l1e` (`mm.c:1006-1031`): the divergence between PV (`!paging_mode_external`, takes `PGT_writable_page`) and HVM/PVH (`paging_mode_external`, skips `get_page_type` on foreign maps) causes the unsynchronized `set_bit(_PGT_non_coherent)` race with another vCPU running `_get_page_type()` (`X43-0038-01`).
  - `put_page_from_l1e` (`mm.c:1239-1241`): on PV-to-PV foreign writable mappings (`l1e_owner != pg_owner && !paging_mode_external(pg_owner)`), dropping `PGT_writable_page` without flushing `l1e_owner`'s vCPUs allows another vCPU (or even the same vCPU with XPTI off / PCID NOFLUSH) to hold a stale writable TLB entry while `pg_owner` retypes the page (`X43-0038-02`).
  - `update_cr3` / `write_ptbase` / `make_cr3`: verified PV64 XPTI, PCID, and `guest_table`/`guest_table_user` switching across vCPUs.
- Leads produced: `X43-0038-01`, `X43-0038-02`.

### k. XSM checks (privileged operations reachable by stub domain or driver domain)
- Checked every XSM and privilege check in lines 1–1408 (with `CONFIG_XSM` off -> dummy policy in `xen/include/xsm/dummy.h`):
  - `get_page_from_l1e` (`mm.c:890,903`): MMIO/dom_io branch requires `iomem_access_permitted` for BOTH `pg_owner` (reverted to `curr->domain` if `dom_io`) AND `l1e_owner`.
  - `get_page_from_l1e` (`mm.c:981-982`): foreign owner-transfer branch checks `(real_pg_owner == NULL) || (pg_owner == l1e_owner) || xsm_priv_mapping(XSM_TARGET, pg_owner, real_pg_owner)`. Verified that for a stub domain (`l1e_owner == stubdom`), passing `foreigndom = DOMID_SELF` hits `pg_owner == l1e_owner`, passing `foreigndom = target_hvm` or `DOMID_IO` fails `xsm_priv_mapping(XSM_TARGET, pg_owner, real_pg_owner)` because neither `target_hvm` nor `dom_io` is privileged or has a target (`domain.c:867`), and passing any unrelated `foreigndom` is blocked earlier by `xsm_mmu_update(XSM_TARGET)` (`dummy.h:651-662`).
  - `domain_get_maximum_gpfn` callers enforce `xsm_memory_stat_reservation` (`memory.c`), `xsm_dm_op` (`dm.c`), and `xsm_mem_access` (`mem_access.c`).
  - Note for `X43-0038-02`: with `CONFIG_XSM` off, `xsm_grant_mapref` (`dummy.h:192-197`) uses `XSM_HOOK` (unrestricted), permitting two PV64 stub domains to establish a writable grant between each other.
- Leads produced: none in chunk XSM checks themselves (`X43-0038-02` relies on default dummy XSM allowing inter-stubdom grants).

### l. Chunk XSA history (including fix completeness at previously fixed sites)
- `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`; inspected `git log --grep="XSA-" -- xen/arch/x86/mm.c` in upstream `xen` (`dev-qubes` on `aws`) for all historical XSAs touching lines 1–1408:
  - **XSA-402 / CVE-2022-26364 (`c1c9cae3a9`)** — added `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` in `get_page_from_l1e` (`mm.c:1029-1031`), plus cache flushes in `cleanup_page_mappings` (`mm.c:2509`) and `_get_page_type` (`mm.c:3106`). **Fix is incomplete**: for foreign writable `_PAGE_WC` mappings of `paging_mode_external` pages, `get_page_from_l1e` skips `get_page_type` (`write == false`), so `set_bit(_PGT_non_coherent, ...)` runs without a type reference and races with the non-atomic `page->u.inuse.type_info |= PGT_validated;` in `_get_page_type` (`mm.c:3123`) (`X43-0038-01`). Also verified Qubes patches `0621` and `1018` (`XEN_MSR_PAT` Linux PAT) against `mm.c:955-967,1014,1030`: slot 1 (`_PAGE_WC`) remains the sole WC entry in `XEN_MSR_PAT`, and `mm.c:955` decodes PAT dynamically via `XEN_MSR_PAT >> (8 * pte_flags_to_cacheattr(l1f))`.
  - **XSA-299 (`2aab06d742`, `18b0ab6978`, `2f126247ef`, `3c15a2d8cc`, `c40b33d726`)** — PV pagetable partial validation/devalidation reference counting in `get_page_and_type_from_mfn`, `put_pt_page`, `get_page_from_l{2,3,4}e`, `put_page_from_l{2,3,4}e`. Re-checked all paths under `!CONFIG_PV_LINEAR_PT`: refcount retention and rollback are balanced.
  - **XSA-273 (`06e8b622d3`, `3165ffef09`)** — PV L1TF checks in `promote_l1_table` (`mm.c:1334-1336`). Under `!CONFIG_SHADOW_PAGING`, `pv_l1tf_check_l1e` calls `domain_crash(d)` and returns `true`, and `promote_l1_table` rolls back slots `0..i-1` cleanly.
  - **XSA-494 / CVE-2026-42488 (`622c9a5ba9`)** — `write_ptbase` passing `v` to `switch_cr3_cr4(v, ...)` (`mm.c:543,551`). Present in `r43`.
  - **XSA-516 / CVE-2026-79609 (`288fb61585`)** — unpatched in `r43` (and `r44`): the out-of-bounds directmap read of `VCPU_cr3` past the 5 TiB PV directmap limit sits in `xen/arch/x86/x86_64/entry.S:170-186` (`restore_all_guest`, outside this chunk; already logged as `X44-0014-03` in `XF44-0014`). Upstream `288fb61585` fixes it by adding a per-domain L4 mapping in `make_cr3` (`mm.c:520-527`), clearing it in `vcpu_destroy_pagetables`, and updating `entry.S`. Because `make_cr3` itself has no internal defect in `r43`, XSA-516 is noted here rather than re-filed as a duplicate lead on `make_cr3`.
- Leads produced: `X43-0038-01`.
