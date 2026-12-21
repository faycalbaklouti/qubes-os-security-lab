# Bug-Class Checklist — X43-0037

Chunk: `X43-0037` (`r43`, class `G`, 1,073 lines, 15 functions)
Files: `xen/arch/x86/include/asm/mm.h:1-656`, `xen/arch/x86/include/asm/page.h:1-417`

## a. Sizes, counts, and indices from a guest
- Checked `get_page_from_mfn()` (`mm.h:416-428`): validates guest-supplied `mfn` via `mfn_valid(mfn)` (`common/pdx.c:32-44`, checking `mfn < max_page`, `!(mfn & pfn_hole_mask)`, and `pdx_group_valid` bitmap) before `get_page(page, d)` dereferences `page` and checks `((x + 2) & PGC_count_mask) <= 2` (`arch/x86/mm.c:2554`) against 58-bit general reference count overflow.
- Checked `pte_flags_to_cacheattr()` (`page.h:371-374`): bitmask `((flags >> 5) & 4) | ((flags >> 3) & 3)` restricts the result to `0..7`, so the caller's `XEN_MSR_PAT >> (8 * pte_flags_to_cacheattr(l1f))` (`arch/x86/mm.c:955`) never shifts a 64-bit value by >= 64.
- Checked `cacheattr_to_pte_flags()` (`page.h:375-378`): bitmask `((cacheattr & 4) << 5) | ((cacheattr & 3) << 3)` restricts output strictly to `PAGE_CACHE_ATTRS` (`_PAGE_PAT | _PAGE_PCD | _PAGE_PWT`), preventing any other PTE flag bit from being set from guest grant `shah->flags`.
- Checked `__virt_to_page()` (`mm.h:345-356`) and `__page_to_virt()` (`mm.h:358-371`): operate only on trusted internal Xen heap/image pointers; verified `sizeof(struct page_info)` power-of-two factor arithmetic has no overflow within `FRAMETABLE_SIZE`.
- Checked `arch_mfns_in_directmap()` (`mm.h:649-654`): called only by `init_node_heap()` (`common/page_alloc.c:579,588`) during boot or dom0-only `XENPF_mem_hotadd`.
- Checked non-function bitmasks and macros: `PGT_*` (`mm.h:26-62`, 55-bit count, non-overlapping flags), `PGC_*` (`mm.h:68-107`, 58-bit count, non-overlapping flags; `PGC_need_scrub` aliases `PGC_allocated` only while in `PGC_state_free`), `l{1,2,3,4}_table_offset()` (`page.h:207-214`, masked to `0..511`), `pgentry_ptr_to_slot()` (`page.h:217-218`, masked to `0..511`), `l{1,2,3,4}e_get_pfn()` (`page.h:58-65`, masked with `PADDR_MASK & PAGE_MASK` for 40-bit PFN), `l{1,2,3,4}e_from_pfn()` (`page.h:107-114`, callers pass validated MFNs `< 2^40`), `get_gpfn_from_mfn()` (`mm.h:517`, callers check `mfn_valid` or hold valid RAM pages; `mm.c:1038` is debug-only `gdprintk`), and `is_xen_fixed_mfn()` (`mm.h:319-321`, called only in `tboot.c:247` and dom0-only `offline_page` after `mfn_valid` at `page_alloc.c:1623`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `page_lock(pg)` (`mm.h:403`): wraps `page_lock_unsafe(pg)` in `lock_evaluate_nospec()` with `CONFIG_SPECULATIVE_HARDEN_LOCK=y`; grepped tree and confirmed zero callers invoke `page_lock_unsafe()` directly.
- Checked `get_page_from_mfn()` (`mm.h:416-428`): `mfn_valid(mfn)` calls `__mfn_valid()` (`common/pdx.c:32-44`), which guards `mfn >= max_page || (mfn & pfn_hole_mask)` with `evaluate_nospec(invalid)` (`lfence`) before indexing `pdx_group_valid`, and `get_page()` executes `cmpxchg` (`lock` prefix) before loading `page_get_owner(page)`. Matches Xen's tree-wide `mfn_valid()` pattern.
- Checked `l{1,2,3}e_from_l{2,3,4}e()` (`page.h:188-204`): all callers walk Xen's own `idle_pg_table`/`common_pgt` (`x86_64/mm.c`, `smpboot.c`, `pv/shim.c`) with masked `l*_table_offset()` indices.
- Leads produced: none.

## c. Guest memory double fetch and guest handle copies
- Checked all 15 functions and all macros in `mm.h:1-656` and `page.h:1-417`: none call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`, and none dereference guest memory (`XEN_GUEST_HANDLE_PARAM` appears only in external declarations at `mm.h:598-600`).
- Checked `l{1,2,3,4}e_read_atomic()` and `l{1,2,3,4}e_write_atomic()` (`page.h:19-36`): wrap single atomic 64-bit `read_atomic`/`write_atomic` accesses (`x86_64/page.h:72-74`).
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `page_lock(pg)` (`mm.h:402-405`), `mm_lock_t` and `mm_rwlock_t` (`mm.h:622-635`): `mm.h` provides the `lock_evaluate_nospec` wrapper and struct definitions only.
- Checked `get_page_from_mfn()` (`mm.h:416-428`): delegates to `get_page()` -> `page_get_owner_and_reference()` (`arch/x86/mm.c:2542-2563`), whose `cmpxchg` loop refuses to take a reference when `count == 0`, preventing races against concurrent page freeing or domain teardown.
- Checked `put_page_and_type()` (`mm.h:430-434`) and `put_page_and_type_preemptible()` (`mm.h:436-443`): release the type reference before the general reference so the page stays alive through type devalidation.
- Leads produced: none.

## e. Reference counts
- Checked `get_page_from_mfn()` (`mm.h:416-428`): acquires one general reference on success; acquires nothing when `!mfn_valid(mfn)`, and `get_page()` drops any transient reference if `owner != d` (`arch/x86/mm.c:2579-2580`).
- Checked `get_page_and_type()` (`mm.h:445-458`): acquires general reference first via `get_page()`, then type reference via `get_page_type()`; on `get_page_type()` failure (`0`), calls `put_page(page)` at `mm.h:453` and returns `0` with no leak.
- Checked `put_page_and_type()` (`mm.h:430-434`): calls `put_page_type(page)` then `put_page(page)` in strict order.
- Checked `put_page_and_type_preemptible()` (`mm.h:436-443`): calls `put_page(page)` only when `put_page_type_preemptible(page) == 0`, preserving the general reference across `-EINTR` and `-ERESTART` preemptions as expected by all 5 callers (`arch/x86/mm.c:3257,3391,3661,3737`, `arch/x86/domain.c:2244`).
- Checked `struct page_info` overlapping unions (`mm.h:129-312`): `nr_validated_ptes`/`partial_flags`/`linear_pt_count` (PV page tables) vs `shadow_flags`/`pagetable_dying` (shadow-only, `!CONFIG_SHADOW_PAGING`) vs `tlbflush_timestamp` (valid only when type count is 0 or free) do not collide.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked every function with an error return: `get_page_from_mfn()` (`mm.h:420-425`), `get_page_and_type()` (`mm.h:451-455`), and `put_page_and_type_preemptible()` (`mm.h:440-442`). Each rolls back or preserves reference ownership completely on failure or preemption.
- Leads produced: none.

## g. Hypercall continuations and preemption
- Checked `put_page_and_type_preemptible()` (`mm.h:436-443`) and all 5 callers (`vcpu_destroy_pagetables`, `new_guest_cr3`, `do_mmuext_op` `MMUEXT_UNPIN_TABLE` and `MMUEXT_NEW_USER_BASEPTR`, `relinquish_memory`): return codes `-EINTR` and `-ERESTART` are returned unmodified without dropping the general reference, allowing callers to track `old_guest_table` / `old_guest_table_partial` or re-set `PGT_pinned` / drop the pin general reference accurately.
- Confirmed none of the 15 inline functions contain loops or unbounded work.
- Leads produced: none.

## h. Debug-only `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Verified Qubes `xen/.config` disables `CONFIG_DEBUG` (`NDEBUG` release build).
- Audited every `ASSERT` in both headers: `__virt_to_page()` (`mm.h:349,350,354`), `__page_to_virt()` (`mm.h:360`), `l{1,2,3,4}e_from_paddr()` (`page.h:126,131,136,141`), `ASSERT_PAGE_IS_TYPE()` / `ASSERT_PAGE_IS_DOMAIN()` (`mm.h:460-465`). None guard untrusted guest inputs (`__virt_to_page`/`__page_to_virt` take internal Xen heap/image pointers; `l{2,3,4}e_from_paddr` are boot-only; `l1e_from_paddr` is unused).
- Confirmed zero `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()` calls in `mm.h` or `page.h`.
- Leads produced: none.

## i. Uninitialised data copied to a guest
- Checked all 15 functions and all macros in `mm.h` and `page.h`: none copy structures or memory to guest space.
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Verified Qubes `xen/.config`: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32` unset, `CONFIG_SHADOW_PAGING` unset, `CONFIG_BIGMEM` unset, `CONFIG_MEM_SHARING` unset.
- Checked `PGT_pae_xen_l2` (`mm.h:50`, `0` when `!CONFIG_PV32`), `compat_pfn_to_cr3()`/`compat_cr3_to_pfn()` (`mm.h:519-520`, only used for `is_pv_32bit_domain`, always false under `!CONFIG_PV32`), `PGC_shadowed_pt` (`mm.h:91`, `0` when `!CONFIG_SHADOW_PAGING`), and `__pdx_t` = `unsigned int` (`mm.h:116`, paired with `MEMF_bits(bits)` in `arch/x86/domain.c:485-513` so `virt_to_pdx(d)` fits in 32 bits and `d` is page-aligned).
- Checked `perms_strictly_increased()` (`page.h:382-395`): shadow callers (`mm/shadow/set.c`) are not built, and the AMD NPT caller (`mm/p2m-pt.c:156`) is gated on `nestedhvm_enabled(d)` (`p2m-pt.c:148`), which is disabled under Qubes defaults and rejected in `HVMOP_set_param` (`hvm.c:4203-4207`).
- Checked `_PAGE_GNTTAB` (`page.h:347-352`): compiled to `0` under `NDEBUG`; callers guard debug-only checks with `#if _PAGE_GNTTAB` (`arch/x86/mm.c:1224`).
- Leads produced: none.

## k. XSM checks
- Verified `CONFIG_XSM` is unset (dummy policy in `xen/include/xsm/dummy.h`).
- Checked callers of every guest-reachable function: `do_mmu_update`, `__do_update_va_mapping`, `get_page_from_l1e`, `xenmem_add_to_physmap_one`, `do_set_gdt`, `do_grant_table_op`, and `populate_physmap` enforce domain ownership, `iomem_access_permitted()`, and XSM hooks prior to calling `mm.h`/`page.h` helpers; boot/dom0-only `arch_mfns_in_directmap()` is behind `XENPF_mem_hotadd`'s `xsm_platform_op` check.
- Leads produced: none.

## l. Chunk XSA history and Qubes patches
- Audited all 17 historical XSAs listed in `xsa-history.tsv` for `mm.h` and `page.h`:
  - `XSA-45` (`6cdc9be2a5f2`), `XSA-58` (`9b167bd2f394`), `XSA-299` (`1b6fa638d210`): preemptible page-table tear-down and `PGT_partial` refcount ownership in `mm.h:235-291`, `get_page_from_mfn`, `get_page_and_type`, `put_page_and_type_preemptible`.
  - `XSA-100` (`a2b4b8c20413`), `XSA-412` (`3b5beaf49033`): VMX APIC access page ownership; no residual global page helper in `mm.h`.
  - `XSA-154` (`c61a6f74f80e`), `XSA-402` (`ae09597da34a`, `1be8707c75bf`): directmap cacheability (`PGC_cacheattr_*` removed, `_PGT_non_coherent` at `mm.h:57-58`, `_PAGE_*` memory-type macros at `page.h:335-340`).
  - `XSA-173` (`4c5d78a10dc8`), `XSA-182` (`e1bff4c2ea3b`): PTE helpers and `l{1,2,3,4}e_has_changed` (`page.h:174-181`) covering all 64 bits against `FASTPATH_FLAG_WHITELIST` (`arch/x86/mm.c:2139-2153`).
  - `XSA-240` (`6987fc7558bd`), `XSA-243` (`824785e469f4`): `linear_pt_count` (`mm.h:290`, with `CONFIG_PV_LINEAR_PT` disabled) and `init_xen_l4_slots` (`mm.h:377`).
  - `XSA-249` (`54e2292e8df7`), `XSA-280` (`789589968ed9`), `XSA-438` (`fb0ff49fe9f7`): shadow page-info fields (`mm.h:172-178,303`), with `CONFIG_SHADOW_PAGING` disabled.
  - `XSA-276` (`7c7f7e8fba01`), `XSA-282` (`8617e69fb830`): removed `XENMEM_rsrc_acq_caller_owned`; `get_platform_badpages` declaration (`mm.h:389`).
  - `XSA-453` (`42a572a38e22`): `page_lock(pg)` speculation barrier (`mm.h:402-403`).
- Audited Qubes release4.3 patches touching this chunk:
  - `0301-x86-mm-add-API-for-marking-only-part-of-a-MMIO-page-.patch` (`mm.h:525-550`): adds only `MMIO_RO_SUBPAGE_GRAN`, `subpage_mmio_ro_add`/`subpage_mmio_write_accept` declarations, and `mfn_t mfn` in `struct mmio_ro_emulate_ctxt`.
  - `1018-x86-Use-Linux-s-PAT.patch` (`page.h:336,338,340`): updates `_PAGE_WC` (`_PAGE_PWT`), `_PAGE_UC` (`_PAGE_PCD | _PAGE_PWT`), and `_PAGE_WT` (`_PAGE_PAT | _PAGE_PCD | _PAGE_PWT`) to match Linux's `XEN_MSR_PAT` (`processor.h:71-78`). Verified consistency with `pte_flags_to_cacheattr()`, `cacheattr_to_pte_flags()`, `get_page_from_l1e()` (`arch/x86/mm.c:955-967,1014,1030`), `hvm_mtrr_pat_init()` (`hvm/mtrr.c:75-85`), `map_pages_to_xen()` superpage `_PAGE_PAT` guard (`arch/x86/mm.c:5587,5707`), and `build_assertions()` (`arch/x86/mm.c:6702-6769`).
- Leads produced: none.

## `scope.tsv` Reachability Check
- Both `xen/arch/x86/include/asm/mm.h` and `xen/arch/x86/include/asm/page.h` are accurately classified as `G`: PV64 stub domains reach `get_page_from_mfn`, `put_page_and_type`, `put_page_and_type_preemptible`, `get_page_and_type`, `cacheattr_to_pte_flags`, `pte_flags_to_cacheattr` (if `iomem_access_permitted`), `invalidate_icache`, `__virt_to_page`, and `__page_to_virt`, while HVM/PVH qubes reach `get_page_from_mfn`, `put_page_and_type`, `get_page_and_type`, `invalidate_icache`, `__virt_to_page`, and `__page_to_virt`.
- Minor refinement to `scope.tsv`'s directory-level note: none of the 15 inline functions in these two headers are called by `XENMEM_access_op`; six of the 15 functions are not guest-reachable under Qubes defaults (`l1e_from_paddr` is unused/not-built, `arch_mfns_in_directmap` and `l{2,3,4}e_from_paddr` are boot/dom0-only, and `perms_strictly_increased` is gated on `nestedhvm_enabled(d)` with `CONFIG_SHADOW_PAGING` off).
