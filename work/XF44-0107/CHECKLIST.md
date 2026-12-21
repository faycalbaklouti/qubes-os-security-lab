# Bug-Class Checklist — Chunk X44-0107 (r44)

Scope covered:
- `xen/arch/x86/include/asm/altp2m.h:1-81`
- `xen/arch/x86/include/asm/mem_sharing.h:1-154`
- `xen/arch/x86/include/asm/mm.h:1-665`

All inline functions, macros, struct definitions, and bitmasks in these three headers were checked against the r44 tree (`/srv/lanes/xenwave/trees/r44`, Xen 4.22.0 + qubes-vmm-xen `main`) and Qubes `xen/.config` (`CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_ALTP2M=y`, `CONFIG_COMPAT=y`, `CONFIG_SPECULATIVE_HARDEN_{ARRAY,BRANCH,GUEST_ACCESS,LOCK}=y`; `CONFIG_PV32`, `CONFIG_PV_LINEAR_PT`, `CONFIG_SHADOW_PAGING`, `CONFIG_MEM_SHARING`, `CONFIG_MEM_PAGING`, `CONFIG_BIGMEM`, `CONFIG_XSM`, `CONFIG_DEBUG` all disabled).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, upper bounds)
- Checked `altp2m_is_eptp_valid()` (`altp2m.h:16-29`): `unsigned int idx` is checked against `d->nr_altp2m` before indexing `d->arch.altp2m_eptp` (`PAGE_SIZE` allocation = `MAX_EPTP` `uint64_t` entries). `BUILD_BUG_ON(MAX_EPTP < MAX_NR_ALTP2M)` and `arch_sanitise_domain_config()` (`xen/arch/x86/domain.c:727`) bound `d->nr_altp2m <= MAX_NR_ALTP2M`. Under Qubes defaults `d->nr_altp2m == 0`, so `idx < 0` short-circuits false.
- Checked `PGT_*` and `PGC_*` bitfields and count widths (`mm.h:22-104`): on x86_64 with `!CONFIG_PV32` and `!CONFIG_SHADOW_PAGING`, `PGT_*` flags occupy bits 55-63 and `PGT_count_mask` bits 0-54 (`PGT_count_width = 55`); `PGC_*` flags occupy bits 57-63 and `PGC_count_mask` bits 0-56 (`PGC_count_width = 57`), with no overlap.
- Checked `struct page_info` fields (`mm.h:125-308`): `nr_validated_ptes` is 10 bits (`PAGETABLE_ORDER + 1`, covering 0..512), `partial_flags` is 1 bit, `linear_pt_count` is `int16_t`; `__pdx_t` is `unsigned int` under `!CONFIG_BIGMEM`, covering `FRAMETABLE_SIZE / sizeof(struct page_info)` (128 GiB / 32 = 4G PDX entries = 16 TiB).
- Checked `virt_to_page()` (`mm.h:341-352`) and `page_to_virt()` (`mm.h:354-367`): only called on Xen-owned directmap/Xen-image pointers or validated `frame_table` pointers. Verified `page_to_virt()` constant-factor division/multiplication `(pg - FRAMETABLE_VIRT_START) / (S / lsb(S)) * (PAGE_SIZE / lsb(S))` is exact for `sizeof(struct page_info)` and cannot overflow 64-bit unsigned arithmetic within `FRAMETABLE_SIZE`.
- Checked `arch_mfns_in_directmap()` (`mm.h:658-663`): `mfn + nr` has no wraparound check, so checked all callers (`init_node_heap()` in `xen/common/page_alloc.c:619,628` <- `_init_heap_pages()` <- boot allocator and dom0-only `XENPF_mem_hotadd` / `transfer_pages_to_heap()`, which validates `spfn < epfn` and physical RAM bounds). No untrusted domain can supply `mfn` or `nr`.
- Checked `is_xen_fixed_mfn()` (`mm.h:315-317`) and `get_gpfn_from_mfn()` (`mm.h:523`): `is_xen_fixed_mfn()` is called only from `offline_page()` (`page_alloc.c:1723`, dom0-only after `mfn_valid`) and `tboot.c:251`; `get_gpfn_from_mfn()` callers index `machine_to_phys_mapping` with valid RAM MFNs or `mfn_valid()`-guarded MFNs.
- Leads: none.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked `altp2m_is_eptp_valid()` (`altp2m.h:27`): indexes `d->arch.altp2m_eptp` through `array_index_nospec(idx, MAX_EPTP)`.
- Checked `page_lock()` (`mm.h:399`): wraps `page_lock_unsafe(pg)` in `lock_evaluate_nospec(...)` (with `CONFIG_SPECULATIVE_HARDEN_LOCK=y`).
- Checked `get_page_from_mfn()` (`mm.h:412-424`): calls `mfn_valid(mfn)` (`__mfn_valid()` in `xen/common/pdx.c:38-56`) before `get_page(page, d)` dereferences `page = mfn_to_page(mfn)`. `__mfn_valid()` guards `mfn >= max_page` and PDX compression bounds with `evaluate_nospec(invalid)` (`pdx.c:52`); the subsequent `test_bit(..., pdx_group_valid)` rejects unbacked PDX holes where `frame_table` has no backing page. No caller of `mfn_valid()` in Xen adds an outer `evaluate_nospec()`. Under PDX offset compression (`pdx.h:207,226`), `pfn_to_pdx_xlate()` masks its table index with `PDX_TBL_MASK` before `mfn_valid()`.
- Checked `virt_to_page()`, `page_to_virt()`, and `mem_sharing.h` stubs: no guest-controlled array indices.
- Leads: none.

## c. Guest memory double fetch and guest handle checks
- Checked all 900 lines of `altp2m.h`, `mem_sharing.h`, and `mm.h`: none of the functions or macros perform `copy_from_guest`, `copy_to_guest`, `__copy_*`, or guest-handle accesses.
- Leads: none.

## d. Locking, lock ordering, RCU, teardown races, and use-after-free
- Checked `page_lock()` (`mm.h:399`): delegates to `page_lock_unsafe()` with `lock_evaluate_nospec()`.
- Checked `altp2m_is_eptp_valid()` (`altp2m.h:16-29`): reads `d->nr_altp2m` (immutable after `domain_create`) and `d->arch.altp2m_eptp[idx]`. Noted that several out-of-chunk callers in `altp2m.c` and `mem_access.c` call it without `altp2m_list_lock(d)` while `do_altp2m_op()` uses `rcu_lock_domain_by_any_id()` rather than `rcu_lock_live_domain_by_id()` (concurrent with `hap_teardown()` freeing `altp2m_eptp`), but `altp2m` is off under Qubes defaults (`nr_altp2m == 0`, `HVM_PARAM_ALTP2M == 0`), so `altp2m_eptp` is never indexed and no attacker can reach `altp2m_is_eptp_valid()`.
- Checked `altp2m_active()` (`altp2m.h:32-35`) and `altp2m_vcpu_idx()` (`altp2m.h:37-40`): plain field reads; `altp2m_active` is only toggled in `hap_enable`/`hap_teardown` and `HVMOP_altp2m_set_domain_state` under `domain_pause_except_self()`.
- Checked `put_page_and_type()` (`mm.h:426-430`), `put_page_and_type_preemptible()` (`mm.h:432-439`), and `get_page_and_type()` (`mm.h:441-454`): general reference is always acquired before type reference and dropped after type reference, preventing UAF during validation or de-validation.
- Leads: none.

## e. Reference counts (leaks and underflows on every path)
- Checked `get_page_from_mfn()` (`mm.h:412-424`): takes no ref when `!mfn_valid(mfn)`; calls `get_page(page, d)` (`mm.c:2563-2580`), which guards count zero/overflow (`((x + 2) & PGC_count_mask) <= 2` in `page_get_owner_and_reference()`) and drops the ref if `owner != d` before returning `false`. Verified all callers pass non-NULL `d`.
- Checked `put_page_and_type()` (`mm.h:426-430`): drops 1 type ref then 1 general ref; non-failing.
- Checked `put_page_and_type_preemptible()` (`mm.h:432-439`): drops the general ref (`put_page`) only when `put_page_type_preemptible(page) == 0`; on `-EINTR` or `-ERESTART`, leaves the caller's general ref intact. Verified all 5 callers (`vcpu_destroy_pagetables`, `new_guest_cr3`, `MMUEXT_UNPIN_TABLE`, `MMUEXT_NEW_USER_BASEPTR` in `mm.c`, and `relinquish_memory` in `domain.c:2310-2346`) handle both `-EINTR` and `-ERESTART` via `old_guest_table` or explicit `put_page` rollback without leak or double-put.
- Checked `get_page_and_type()` (`mm.h:441-454`): calls `get_page(page, domain)`, and if `get_page_type(page, type)` fails, rolls back with `put_page(page)` and returns `0`.
- Leads: none.

## f. Error paths leaving state half-updated
- Checked `get_page_and_type()` (`mm.h:447-451`): rolls back general ref if type acquisition fails.
- Checked `put_page_and_type_preemptible()` (`mm.h:436-437`): preserves general ref when `put_page_type_preemptible()` returns `-EINTR` or `-ERESTART`.
- Checked `get_page_from_mfn()` (`mm.h:416-421`): returns `NULL` with no retained state on failure.
- Checked remaining functions in `altp2m.h`, `mem_sharing.h`, and `mm.h`: pure readers, address converters, or constant stubs with no state mutation.
- Leads: none.

## g. Hypercall continuations and preemption
- Checked `put_page_and_type_preemptible()` (`mm.h:432-439`): propagates `-EINTR`/`-ERESTART` directly from `put_page_type_preemptible()` so callers can create hypercall continuations via `old_guest_table`.
- Checked `get_page_and_type()` (`mm.h:441-454`): calls non-preemptible `get_page_type()`. Verified all compiled callers (`pv_set_gdt`, `guest_physmap_add_page`, `ioreq_server_alloc_mfn`, `vmx_alloc_vlapic_mapping`, `vmtrace_alloc_buffer`, `dom0_construct`) pass only `PGT_writable_page` or `PGT_seg_desc_page`, never L2/L3/L4 page tables.
- Checked `put_page_and_type()` (`mm.h:426-430`): calls non-preemptible `put_page_type()`. Verified callers only pass pages holding non-preemptible types (`PGT_writable_page`, `PGT_seg_desc_page`, `PGT_l1_page_table`).
- No loops or guest-controlled iteration counts exist in any function in this chunk.
- Leads: none.

## h. `ASSERT()`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked `altp2m_is_eptp_valid()` (`altp2m.h:23`): `ASSERT(d->nr_altp2m <= MAX_NR_ALTP2M)` is backed by runtime validation in `arch_sanitise_domain_config()` (`domain.c:727`).
- Checked `mem_sharing_unshare_page()` (`mem_sharing.h:66`, `#ifdef CONFIG_MEM_SHARING`): `BUG_ON(rc && (rc != -ENOMEM))` is not compiled (`CONFIG_MEM_SHARING` disabled).
- Checked `mem_sharing_unshare_page()` (`mem_sharing.h:122`) and `mem_sharing_notify_enomem()` (`mem_sharing.h:129`): `ASSERT_UNREACHABLE()` is a no-op under `!CONFIG_DEBUG` (`xen/include/xen/bug.h:146`), and all callers are guarded by `p2m_is_shared(t)` which can never be true when `CONFIG_MEM_SHARING` is off.
- Checked `virt_to_page()` (`mm.h:345-350`) and `page_to_virt()` (`mm.h:356`): `ASSERT` checks are debug invariants on trusted hypervisor pointers only.
- Checked `ASSERT_PAGE_IS_TYPE` / `ASSERT_PAGE_IS_DOMAIN` (`mm.h:456-461`): used only as debug checks in `pv_destroy_ldt()` (`descriptor-tables.c:42-43`).
- Checked `gdprintk` in `get_page_from_mfn()` (`mm.h:418`): compiles to an empty inline under `NDEBUG` (`xen/include/xen/lib.h:98-100`), so no console spam is possible in release builds.
- Leads: none.

## i. Uninitialised data copied to a guest
- Checked all functions and structs in `altp2m.h`, `mem_sharing.h`, and `mm.h`: none populate or copy guest-visible structures.
- Leads: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Checked `CONFIG_PV32` guards (`mm.h:46-51`, `mm.h:618-626`): disabled in Qubes `xen/.config`, so `PGT_pae_xen_l2 == 0` and `domain_clamp_alloc_bitsize` is absent.
- Checked `compat_pfn_to_cr3` / `compat_cr3_to_pfn` (`mm.h:525-526`): unused by PV64 stub domains and HVM/PVH qubes; `compat_arch_memory_op()` (`x86_64/compat/mm.c:154,157`) calls the same constant-0 `mem_sharing_get_nr_*` stubs as native.
- Checked `struct page_info` union (`mm.h:223-307`): `linear_pt_count` (PV-only, and `CONFIG_PV_LINEAR_PT` is off) does not overlap `pagetable_dying` (HVM-only) or active `tlbflush_timestamp` (zero type count / free pages only).
- Checked domain-type reachability: PV64 stub domains reach `get_page_from_mfn`, `put_page_and_type`, `put_page_and_type_preemptible`, and `get_page_and_type` via PV MMU/GDT/grant hypercalls; HVM/PVH qubes reach `altp2m_active`, `mem_sharing_is_fork`, `mem_sharing_fork_page`, `mem_sharing_get_nr_*`, `get_page_from_mfn` (`xenmem_add_to_physmap_one`), `put_page_and_type`, `get_page_and_type`, `virt_to_page`, and `page_to_virt`.
- Leads: none.

## k. XSM checks for stub domains and driver domains
- Checked `mem_sharing_get_nr_saved_mfns()` / `mem_sharing_get_nr_shared_mfns()` (`mem_sharing.h:110-118`): called from `XENMEM_get_sharing_freed_pages` / `XENMEM_get_sharing_shared_pages` without an XSM check, but both return constant `0` under `!CONFIG_MEM_SHARING` (no info leak).
- Checked `altp2m_is_eptp_valid()` / `altp2m_vcpu_idx()` (`altp2m.h:16-40`): `do_altp2m_op()` checks `xsm_hvm_altp2mhvm_op()` and requires dom0-configured `nr_altp2m > 0` and `HVM_PARAM_ALTP2M != disabled` (`xsm_hvm_param_altp2mhvm` requires `XSM_PRIV`); `mem_access_memop()` checks `xsm_mem_access(XSM_DM_PRIV, d)` and `vm_event_check_ring()` and passes `altp2m_idx = 0`.
- Checked `arch_mfns_in_directmap()` (`mm.h:658-663`): only reachable at boot or via `XENPF_mem_hotadd` gated by `xsm_platform_op(XSM_PRIV)`.
- Checked `get_page_from_mfn()` / `get_page_and_type()`: `get_page()` enforces `owner == d` and callers enforce `xsm_mmu_update()` / `xsm_mmuext_op()` / target-domain permissions.
- Leads: none.

## l. Chunk XSA history
- `altp2m.h` and `mem_sharing.h`: no entries in `xsa-history.tsv`.
- `mm.h`: reviewed all 14 XSAs in `xsa-history.tsv` (`XSA-45`, `XSA-58`, `XSA-100`, `XSA-240`, `XSA-243`, `XSA-249`, `XSA-276`, `XSA-280`, `XSA-282`, `XSA-299`, `XSA-402`, `XSA-412`, `XSA-438`, `XSA-453`):
  - XSA-45 / XSA-58 / XSA-299 (preemptible page-table refcounting and `PGT_partial` / `partial_flags`): `put_page_and_type_preemptible()` preserves the general ref on `-EINTR`/`-ERESTART`, `struct page_info` separates `nr_validated_ptes` and `partial_flags`, and all 5 callers handle preemption without refcount imbalance.
  - XSA-240 (linear page-table recursion): `CONFIG_PV_LINEAR_PT` is disabled in Qubes `xen/.config` and `linear_pt_count` remains present in `struct page_info`.
  - XSA-249 / XSA-280 (shadow refcount width and `shadow_flags` sizing): `CONFIG_SHADOW_PAGING` is disabled in Qubes `xen/.config` and `PAGE_SH_REFCOUNT_WIDTH = PGT_count_width - 7 = 48` fits cleanly within `u.sh`.
  - XSA-402 (directmap cacheability / `PGT_non_coherent`): `PGC_cacheattr_*` has been removed and `_PGT_non_coherent` at `PG_shift(9)` does not collide with `PGT_count_mask`.
  - XSA-453 (speculation barriers on open-coded locks): `page_lock()` wraps `page_lock_unsafe()` with `lock_evaluate_nospec()` (`mm.h:399`); no other open-coded locks exist in this chunk (`mem_sharing.c`'s `_page_lock()` is not built).
  - XSA-100 / XSA-243 / XSA-276 / XSA-282 / XSA-412 / XSA-438: touched declarations or separate subsystems with no recurrence in these headers.
- Leads: none.
