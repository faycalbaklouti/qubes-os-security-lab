# Bug-Class Checklist — Chunk X44-0137 (`r44`)

Scope reviewed across all 12 classes:
- `xen/include/xen/domain_page.h:1-80`
- `xen/include/xen/mm-frame.h:1-76`
- `xen/include/xen/mm.h:1-666`

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound

- Checked `mfn_add()` (`xen/include/xen/mm-frame.h:17-20`) and `gfn_add()` (`xen/include/xen/mm-frame.h:47-50`): both add `unsigned long i` to the unboxed `unsigned long` frame number (`mfn_x(mfn) + i`, `gfn_x(gfn) + i`) with `__must_check`. Arithmetic is 64-bit unsigned (`unsigned long` on `CONFIG_X86_64=y`); extent orders and loop counters in `xen/common/memory.c:242-244,297,573` and `xen/arch/x86/mm/p2m.c` are range-checked by callers, and `mfn_valid()` / P2M bounds checks run on resulting frame numbers.
- Checked `mfn_max()`, `mfn_min()`, `mfn_eq()`, `gfn_max()`, `gfn_min()`, `gfn_eq()` (`xen/include/xen/mm-frame.h:22-35,52-65`) and `TYPE_SAFE(unsigned long, mfn|gfn|pfn)` (`xen/include/xen/mm-frame.h:7,37,67`): all operate on `unsigned long` without narrowing casts or signed conversions, and `max()` / `min()` in `xen/include/xen/macros.h:129` evaluate each argument once with compile-time type checking.
- Checked `MEMF_node()`, `MEMF_get_node()`, and `MEMF_bits()` macros (`xen/include/xen/mm.h:231-236`): `MEMF_node_mask` is `0xff` (`sizeof(nodeid_t) == 1`), `BUILD_BUG_ON((_MEMF_bits - _MEMF_node) < (8 * sizeof(nodeid_t)))` in `xen/common/page_alloc.c:988` enforces non-overlap between node bits `[16..23]` and `MEMF_bits(n)` `[24..31]`, and guest-controlled `address_bits` in `xen/common/memory.c:1174-1188` (`construct_memop_from_reservation`) is extracted from an 8-bit field (`(r->mem_flags >> XENMEMF_address_bits_shift) & XENMEMF_address_bits_mask`) and rejected when `< get_order_from_pages(max_page) + PAGE_SHIFT` unless `XENMEMF_exact_node_request` is rejected or clamped via `domain_clamp_alloc_bitsize()`.
- Checked `get_order_from_bytes(paddr_t size)` (`xen/include/xen/mm.h:535-544`) and `get_order_from_pages(unsigned long nr_pages)` (`xen/include/xen/mm.h:546-555`):
  - For `size == 0`, `(size - 1) >> PAGE_SHIFT` wraps `paddr_t` (`uint64_t`) to `0xfffffffffffffULL` and returns `52`; for `nr_pages == 0`, `nr_pages--` wraps `unsigned long` to `~0UL` and returns `64`. Verified every x86 caller in `r44`: `xen/common/xmalloc_tlsf.c:545,613-623` (`_xmalloc` returns `ZERO_BLOCK_PTR` for `size == 0` and checks `size + align < size` before `xmalloc_whole_pages`), `xen/common/xmalloc_tlsf.c:716-722` (`xfree` filters `NULL` and `ZERO_BLOCK_PTR`, and `PFN_ORDER` is positive for whole-page blocks), `xen/common/domain.c:392-396` (`vmtrace_alloc_buffer` returns early when `!d->vmtrace_size`), `xen/drivers/passthrough/vtd/iommu.c:255,764-770` (`npages > 0`, and `page_count` checked non-zero power-of-two at line 764), `xen/common/memory.c:1183` (`max_page > 0`), and `alloc_heap_pages()` rejects `order > MAX_ORDER`.
- Checked `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`): compares `uint32_t page->tlbflush_timestamp <= tlbflush_current_time()` without accounting for `tlbflush_current_time() == 0` during 32-bit `tlbflush_clock` wraparound (`0xffffffffU -> 0` in `xen/arch/x86/flushtlb.c:41-61`) or when `!tlb_clk_enabled` (`xen/arch/x86/include/asm/flushtlb.h:27-31`), causing non-zero `page->tlbflush_timestamp` values to fail `<= 0` and skip TLB flushing, and allowing `0` timestamps in multi-page loops to be overwritten by positive timestamps via `page->tlbflush_timestamp > *tlbflush_timestamp` at line 609.
- Leads produced: `X44-0137-01`.

## b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`

- Checked all 50 functions and all macros in `domain_page.h:1-80`, `mm-frame.h:1-76`, and `mm.h:1-666` for array indexing or pointer arithmetic on guest-supplied indices.
- `pdx_to_page(page->list.next)` and `pdx_to_page(page->list.prev)` in `xen/include/xen/mm.h:302,308,370-371,383-384` index `frame_table` using Xen-internal `page_info->list.{next,prev}` PDX fields maintained exclusively under `heap_lock`, `d->page_alloc_lock`, `p2m->lock`, or IOMMU/per-CPU list locks, never from guest-supplied indices.
- `pfn_x()` (`xen/include/xen/mm-frame.h:67`) is used by `L1_LOGDIRTY_IDX..L4_LOGDIRTY_IDX` in `xen/arch/x86/include/asm/paging.h:163-168` after `VALID_M2P(pfn_x(pfn))` validation in `xen/arch/x86/mm/paging.c:270,372` on internal logdirty radix-tree pointers allocated per domain.
- Leads produced: none.

## c. Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`

- Checked `domain_page.h:1-80`, `mm-frame.h:1-76`, and `mm.h:1-666` for guest memory accesses and guest handle operations: none of the functions or macros in this chunk dereference guest virtual/physical memory or take `XEN_GUEST_HANDLE` parameters.
- Checked macro argument single-evaluation across all function-like macros in the chunk:
  - `UNMAP_DOMAIN_PAGE(p)` (`domain_page.h:75-78`) evaluates `p` to pass to `unmap_domain_page(p)` and then zeroes `(p) = NULL` (lvalue pointer variable in callers, analogous to `FREE_XENHEAP_PAGES` / `FREE_DOMHEAP_PAGES` in `mm.h:98-103,149-154`, which copy `(p)` to `_ptr_` before `(p) = NULL`).
  - `MEMF_node(n)`, `MEMF_get_node(f)`, `MEMF_bits(n)` (`mm.h:233-236`), `INIT_PAGE_LIST_HEAD(head)` (`mm.h:280`), `INIT_PAGE_LIST_ENTRY(ent)` (`mm.h:281`), and `page_list_for_each*` (`mm.h:439-448,528-532`) are only invoked on local C variables or struct lvalues, never on volatile guest memory.
- Leads produced: none.

## d. Locking: missing lock, wrong order, lock dropped while state reused, RCU, races with teardown, use after free

- Checked `page_list_*` mutators and accessors (`xen/include/xen/mm.h:284-437` and `!CONFIG_BIGMEM` vs `CONFIG_BIGMEM` `457-526`): callers protect list heads with `heap_lock` (free heap / scrub lists), `d->page_alloc_lock` (`d->page_list`, `d->xenpage_list`, `d->extra_page_list`, `d->arch.relmem_list`), `p2m_lock`, or `pcidevs_lock` / per-CPU interrupt/CPU-hotplug serialization (`iommu`). Verified `page_list_del2()` (`mm.h:380-392`) is called from `arch_free_heap_page()` (`xen/arch/x86/include/asm/mm.h:647`) while holding `d->page_alloc_lock` in `free_domheap_pages()` (`xen/common/page_alloc.c:2752,2766`) and `free_domstatic_page()`.
- Checked `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`) and `filtered_flush_tlb_mask()` (`xen/include/xen/mm.h:616-627`) across their callers and lock boundaries:
  - In `alloc_heap_pages()` (`xen/common/page_alloc.c:1102-1109`), `accumulate_tlbflush()` runs under `heap_lock` before `init_free_page_fields(&pg[i])`, except when `memflags & MEMF_no_tlbflush` (`xen/include/xen/mm.h:226`) is set.
  - When `populate_physmap()` (`xen/common/memory.c:246-256`) sets `a->memflags |= MEMF_no_tlbflush` during domain creation (`!d->creation_finished`), `alloc_heap_pages()` skips `accumulate_tlbflush()` and executes `init_free_page_fields(&pg[i])` (`xen/common/page_alloc.c:966-970`), writing `pg->u.inuse.type_info = 0` before releasing `heap_lock`. Because `u.inuse.type_info` shares `union u` (`xen/arch/x86/include/asm/mm.h:159-199`) with `u.free.need_tlbflush`, `populate_physmap()`'s subsequent `accumulate_tlbflush(&need_tlbflush, &page[j], &tlbflush_timestamp)` at `xen/common/memory.c:402` always reads `page->u.free.need_tlbflush == false` (`xen/include/xen/mm.h:606`) and never calls `filtered_flush_tlb_mask()`, leaving stale writable PV TLB mappings on other pCPUs pointing to pages reassigned to the newly created domain.
  - Also checked `accumulate_tlbflush()` interaction with asynchronous `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` (`xen/arch/x86/flushtlb.c:41-61`, `xen/arch/x86/smp.c:297-309`): while `tlbflush_clock == 0` before the softirq finishes shooting down remote pCPU TLBs, `page->tlbflush_timestamp <= tlbflush_current_time()` evaluates `false` for all pre-wrap non-zero timestamps, skipping the synchronous TLB shootdown before page reuse.
- Checked `put_page_alloc_ref()` (`xen/include/xen/mm.h:642-660`): uses atomic `test_and_clear_bit(_PGC_allocated, &page->count_info)` so concurrent callers (e.g. `guest_remove_page()` racing `relinquish_memory()`) drop the allocation reference at most once.
- Leads produced: `X44-0137-01`, `X44-0137-02`.

## e. Reference counts: `get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant map counts, leaks/underflows

- Checked `put_page_alloc_ref()` (`xen/include/xen/mm.h:642-660`): clears `_PGC_allocated` atomically and calls `put_page(page)` once when `_PGC_allocated` was set. Audited all 7 compiled x86 callers in `r44`:
  - `xen/common/memory.c:513,550,552` (`guest_remove_page`): acquires `get_page(page, d)` at line 513 before `put_page_alloc_ref(page)` at line 550 and drops its own ref via `put_page(page)` at line 552.
  - `xen/common/ioreq.c:284,303-304,322-323` (`ioreq_server_alloc_mfn` / `ioreq_server_free_mfn`): holds `get_page_and_type(page, s->target, PGT_writable_page)` across the lifetime of `iorp->page`, calling `put_page_alloc_ref(page)` before `put_page_and_type(page)`.
  - `xen/common/domain.c:379-380,401,424-425` (`vmtrace_free_buffer` / `vmtrace_alloc_buffer`): holds `get_page_and_type(&pg[i], d, PGT_writable_page)` on every index `0..i-1` before `put_page_alloc_ref(&pg[i])` on both teardown and partial-allocation rollback (note: on `refcnt_err` in `vmtrace_alloc_buffer` lines 416-426, indices `>= i` intentionally retain `PGC_allocated | 1` on `d->extra_page_list` to be cleaned up at domain teardown, as documented in the comment at lines 417-420).
  - `xen/common/grant_table.c:1855,1881` (`gnttab_unpopulate_status_frames`): `gt->status[i]` pages are `alloc_xenheap_page()` frames (`PGC_xen_heap` set via `share_xen_page_with_guest()`), matching `(page->count_info & (PGC_xen_heap | PGC_count_mask)) > 1`.
  - `xen/arch/x86/domain.c:2299,2351,2397` (`relinquish_memory`): holds `get_page(page, d)` acquired at line 2299 until `put_page(page)` at line 2397.
  - `xen/arch/x86/hvm/vmx/vmx.c:3558,3584-3585` (`vmx_free_vlapic_mapping`): holds `get_page_and_type(pg, d, PGT_writable_page)` acquired in `vmx_alloc_vlapic_mapping()` at line 3558 until line 3585.
  - `xen/arch/x86/mm/p2m-pod.c:246,253-254` (`p2m_pod_set_cache_target`): acquires `get_page(page + i, d)` at line 246 before `put_page_alloc_ref(page + i)` at line 253.
- Checked `is_special_page()` (`xen/include/xen/mm.h:257-260`) and `share_xen_page_with_privileged_guests()` (`xen/include/xen/mm.h:636-640`): neither leaks or underflows references (`share_xen_page_with_guest` sets `PGC_xen_heap | PGC_allocated | 1` and `PGT_validated | 1` on fresh xenheap pages owned by `dom_xen`).
- Leads produced: none.

## f. Error paths that leave state half-updated

- Checked list mutators `page_list_add()`, `page_list_add_tail()`, `__page_list_del_head()`, `page_list_del()`, `page_list_del2()`, `page_list_remove_head()`, `page_list_move()`, and `page_list_splice()` (`xen/include/xen/mm.h:311-437`): infallible pointer/PDX updates with no early-failure exits. Verified `page_list_splice(list, head)` leaves `list` uninitialized on return (matching Linux `list_splice`) and checked all three callers in `r44` (`xen/arch/x86/domain.c:2569-2570`, `xen/drivers/passthrough/x86/iommu.c:736-737`, and local stack variable `list` at function exit in `xen/arch/x86/pv/shim.c:982`).
- Checked `__map_domain_page_global()` (`xen/include/xen/domain_page.h:49-52`): returns `NULL` on `vmap` failure (`xen/arch/x86/domain_page.c:308`), and checked callers (`event_fifo.c:437`, `domain.c:1887`, `hvm.c:2727`, `ioreq.c:294`, `memory.c:2138`, `physdev.c:241`, `viridian.c:225`, `vpmu.c:525`) check for `NULL` and release acquired page/type references on failure.
- Leads produced: none.

## g. Hypercall continuations and preemption: guest-controlled counters, progress, unbounded work

- Checked loops inside chunk X44-0137:
  - `get_order_from_bytes()` (`xen/include/xen/mm.h:540-541`) and `get_order_from_pages()` (`xen/include/xen/mm.h:551-552`) shift a 64-bit unsigned integer right by 1 per iteration, terminating in at most 64 iterations (`O(1)` bounded work).
  - `filtered_flush_tlb_mask()` (`xen/include/xen/mm.h:616-627`) iterates once over `cpu_online_map` via `tlbflush_filter()`, bounded by `nr_cpu_ids`.
  - `page_list_for_each*` macros (`xen/include/xen/mm.h:439-448`): callers in long teardown/relinquish paths (`xen/arch/x86/domain.c:2305`, `xen/arch/x86/mm/p2m.c:1814`) check `hypercall_preempt_check()` inside the loop body.
- Checked `populate_physmap()` preemption interaction with `accumulate_tlbflush()` (`xen/common/memory.c:271-275,382-389,402,420-421`): on preemption (`goto out`), `populate_physmap()` executes `if ( need_tlbflush ) filtered_flush_tlb_mask(tlbflush_timestamp);`, which is never entered because `need_tlbflush` remains `false` after `init_free_page_fields()` zeroes `u.free.need_tlbflush` (including across stashed allocations via `stash_allocation()` / `get_stashed_allocation()`).
- Leads produced: `X44-0137-02`.

## h. Checks that exist only as `ASSERT()`, and guest-reachable `BUG()`, `BUG_ON()`, `domain_crash()`, or `panic()`

- Checked every `ASSERT()`, `BUG()`, and `BUG_ON()` in chunk X44-0137:
  1. `xen/include/xen/mm.h:431-432` in `page_list_splice()`:
     - `ASSERT(first->list.prev == PAGE_LIST_NULL);`
     - `ASSERT(first->list.prev == at->list.prev);`
     - In release builds (`# CONFIG_DEBUG is not set` in Qubes `xen/.config`), `page_list_splice()` unconditionally overwrites `at->list.prev = page_to_pdx(last)` at line 436 and sets `head->next = first` at line 433, while `first` and `at` are heads of valid `page_list_head` lists whose `list.prev` was set to `PAGE_LIST_NULL` by `page_list_add()` / `page_list_add_tail()` / `__page_list_del_head()`. No guest input can violate this list invariant.
  2. `xen/include/xen/mm.h:657` in `put_page_alloc_ref()`:
     - `BUG_ON((page->count_info & (PGC_xen_heap | PGC_count_mask)) <= 1);`
     - Active in release builds. Checked all 7 compiled x86 callers (listed under class `e`): in every domheap path, the caller holds at least one live general reference (`get_page` or `get_page_and_type`) in addition to the `_PGC_allocated` reference being cleared, and `test_and_clear_bit(_PGC_allocated, &page->count_info)` at line 655 ensures only the single thread that cleared `_PGC_allocated` executes line 657 while both `_PGC_allocated`'s refcount (+1) and the caller's own refcount (+1) are still present in `PGC_count_mask` (`count >= 2`), or `PGC_xen_heap` (`1UL << ... > 1`) is set (`grant_table.c:1881`).
- Also checked `pdx_to_page(page->list.next)` / `pdx_to_page(page->list.prev)` in `page_list_del()` (`xen/include/xen/mm.h:370-371`) and `page_list_del2()` (`xen/include/xen/mm.h:383-384`): when `page` is at the head or tail of the list, `page->list.prev` or `page->list.next` is `PAGE_LIST_NULL` (`~0U`), so `pdx_to_page(PAGE_LIST_NULL)` computes an out-of-range pointer `frame_table + 0xffffffffUL`, but `__page_list_del_head()` (`mm.h:346-363`) checks `head->next == page` (and `head->tail != page`) and `head->tail == page`, ensuring `prev` is never dereferenced when `page == head->next` and `next` is never dereferenced when `page == head->tail`.
- Leads produced: none.

## i. Data copied to a guest that wasn't fully initialised (padding, partial structures)

- Checked all structures, unions, and functions in `domain_page.h:1-80`, `mm-frame.h:1-76`, and `mm.h:1-666`: `mfn_t`, `gfn_t`, `pfn_t`, `struct npfec`, `struct page_list_head`, `union add_to_physmap_extra`, and `enum XENSHARE_flags` are hypervisor-internal types and are never copied directly to guest memory.
- Checked whether missed TLB invalidation in `accumulate_tlbflush()` exposes uninitialized/stale host memory mappings across domains: covered by `X44-0137-01` and `X44-0137-02` (stale PV TLB entry retention rather than hypervisor-to-guest structure copy).
- Leads produced: none.

## j. 32-bit compat translation; differences between PV, HVM and PVH paths; state of other vCPUs

- Checked PV vs HVM/PVH differences affecting functions in this chunk:
  - In Qubes defaults (`CONFIG_PV=y`, `# CONFIG_PV32 is not set`, `CONFIG_HVM=y`, `# CONFIG_SHADOW_PAGING is not set`), AppVMs are PVH (auto-translated HAP, `paging_mode_translate(d) == true`) and HVM device models run in 64-bit PV Linux stubdomains (`!paging_mode_translate(d)`).
  - PV64 stubdomains install direct machine-frame L1 PTEs into hardware CR3 page tables via `HYPERVISOR_mmu_update` (`mod_l1_entry`, `xen/arch/x86/mm.c:2152-2257`), which updates the PTE in memory without flushing the local pCPU's TLB. Hypercall entry/exit preserves guest TLB entries (`opt_xpti_domu == 0` on AMD and `RDCL_NO` Intel CPUs in `xen/arch/x86/spec_ctrl.c:386-392`; `X86_CR3_NOFLUSH` with `PCID_XPTI` on older Intel CPUs in `xen/arch/x86/pv/domain.c:60,448-499`). Thus Xen relies on `accumulate_tlbflush()` + `filtered_flush_tlb_mask()` (`xen/include/xen/mm.h:602-627`) to shoot down stale PV64 stubdomain TLB entries on other pCPUs before a freed page is reused by another domain or Xen.
  - Checked nested-hypervisor mode (`xen/arch/x86/guest/hypervisor.c:45-46`), where `tlb_clk_enabled = false` causes `tlbflush_current_time()` to return `0` (`xen/arch/x86/include/asm/flushtlb.h:27-31`) and `page_set_tlbflush_timestamp()` to become a no-op (`flushtlb.h:36-37`), leaving `page->tlbflush_timestamp` holding the overlapping PV page-table union field `nr_validated_ptes = 512` (`xen/arch/x86/mm.c:2709`, `xen/arch/x86/include/asm/mm.h:229,283`) after PV page-table demotion and free, so `accumulate_tlbflush()` evaluates `512 <= 0` (`false`) and skips `filtered_flush_tlb_mask()`.
- Checked 32-bit compat paths: `mfn_t`, `gfn_t`, `pfn_t` are always 64-bit `unsigned long` inside the 64-bit hypervisor; compat callers (`compat_memory_op`) translate 32-bit `compat_pfn_t` extents before calling `xen/common/memory.c`.
- Leads produced: `X44-0137-01`, `X44-0137-02`.

## k. XSM: privileged operation reached by stub domain or driver domain without the right `xsm_*` check

- Checked how stub domains (`is_control_domain(d) == false`, `curr_d->target == target_hvm`, `XSM_DM_PRIV` under `CONFIG_XSM=n` dummy policy in `xen/include/xsm/dummy.h`) and driver domains (`XSM_TARGET` / self) reach functions in this chunk:
  - `share_xen_page_with_privileged_guests()` (`xen/include/xen/mm.h:636-640`) and `mfn_min()` (`xen/include/xen/mm-frame.h:27-30`) are only called during hypervisor boot or behind `XENPF_mem_hotadd` (`do_platform_op`, gated by `xsm_platform_op(XSM_PRIV)` which rejects non-dom0 callers under `dummy.h`).
  - `gfn_max()` (`xen/include/xen/mm-frame.h:52-55`) is reachable at `xen/arch/x86/mm/p2m-pod.c:1225` if a stubdomain invokes `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` on its target HVM domain (`xsm_memory_adjust_reservation` allows `XSM_TARGET`); `gfn_max()` itself performs a side-effect-free `unsigned long` maximum.
  - `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`) is reachable from any domain (including PV64 stubdomains, PVH qubes, and HVM driver domains) via `XENMEM_increase_reservation` / `XENMEM_populate_physmap` (`XSM_TARGET`) and cross-domain page reuse during dom0 domain creation.
- Leads produced: none (no missing XSM gate in chunk X44-0137; `X44-0137-01` and `X44-0137-02` are reachable through permitted `XSM_TARGET` memory hypercalls).

## l. Chunk's own XSA history: same class of bug again in this chunk, and completeness of fixes

Checked all four XSAs recorded in `xsa-history.tsv` for `xen/include/xen/mm.h` (`domain_page.h` and `mm-frame.h` have no XSA history entries):
- `XSA-222` (`b614f642c35d`, `guest_remove_page()` return-value semantics in `xen/include/xen/mm.h:584`): verified `int __must_check guest_remove_page(struct domain *d, unsigned long gmfn)` and `int __must_check steal_page(...)` (`mm.h:584-586`) carry `__must_check` and negative-errno semantics, and checked all other functions returning `mfn_t`/`gfn_t`/pointers/bools in this chunk (`mfn_add`, `gfn_add`, `get_page`, `page_get_owner_and_reference`, `domain_adjust_tot_pages` all carry `__must_check`).
- `XSA-311` (`b4f042236ae0` / `43ab30b13fe8`, AMD IOMMU dynamic paging height cleanup): no remaining dynamic-height helper or declaration in `mm.h`; AMD IOMMU quarantine list moves using `page_list_move()` (`mm.h:404-411`) were checked at `xen/drivers/passthrough/amd/iommu_map.c:874,892`.
- `XSA-346` (`5777a3742d88`, `union add_to_physmap_extra` `ppage` reference retention across deferred IOMMU/CPU TLB flushes in `xen/include/xen/mm.h:562-578`): verified `union add_to_physmap_extra` declaration and `guest_remove_page()`'s `iommu_dont_flush_iotlb` suspension (`xen/common/memory.c:530-539`).
- `XSA-511` (`ed7e656e6c18`, `"xen/page_alloc: ensure TLB flush is done ahead of page scrubbing"`):
  1. Verified that `ed7e656e6c18` is **absent** from both Qubes `r44` (`qubes-vmm-xen` `main` 4.22.0-1) and Qubes `r43` (`qubes-vmm-xen` `release4.3` 4.19.6-9): `_MEMF_no_tlbflush` / `MEMF_no_tlbflush` (`xen/include/xen/mm.h:225-226`) and `populate_physmap()`'s deferred `accumulate_tlbflush()` loop (`xen/common/memory.c:399-404`) are still present in both Qubes trees. Further, checking the interaction between `MEMF_no_tlbflush` (`mm.h:226`), `init_free_page_fields()` (`page_alloc.c:966-970,1106`), and `accumulate_tlbflush()` (`mm.h:606`) showed that `populate_physmap()`'s deferred TLB flush does not merely run after scrubbing — it never runs at all because `init_free_page_fields()` zeroes `u.inuse.type_info` (aliasing `u.free.need_tlbflush`) before `populate_physmap()` calls `accumulate_tlbflush()`, affecting default Qubes installations without `xsm=silo` or `scrub-domheap` (`X44-0137-02`).
  2. Checked whether `ed7e656e6c18` in upstream Xen (`4.23-unstable`) completely fixed TLB-flush omission in `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`): `ed7e656e6c18` left `accumulate_tlbflush()`'s body unchanged, so `page->tlbflush_timestamp <= tlbflush_current_time()` still omits the `tlbflush_current_time() == 0` forced-flush case required during 32-bit `tlbflush_clock` wraparound and when `tlb_clk_enabled == false` (`X44-0137-01`).
- Leads produced: `X44-0137-01`, `X44-0137-02`.
