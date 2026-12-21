# Bug-Class Checklist — Chunk X44-0117 (`r44`)

Files reviewed:
- `xen/arch/x86/mm/hap/guest_walk.c:1-136`
- `xen/arch/x86/mm/hap/guest_walk_2.c:1-2`
- `xen/arch/x86/mm/hap/guest_walk_3.c:1-2`
- `xen/arch/x86/mm/hap/guest_walk_4.c:1-2`
- `xen/arch/x86/mm/hap/hap.c:1-905`
- `xen/arch/x86/mm/hap/nested_ept.c:1-275`

## Reachability check against `scope.tsv`

`scope.tsv` assigns class `G` to all six files with the shared note:
`memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`.

Checked against the `r44` code:
- `guest_walk.c` and `guest_walk_{2,3,4}.c`: reached by every HVM and PVH qube through `paging_gva_to_gfn()` (`p2m.c:1680`) during instruction emulation and linear guest memory copies; `paging_ga_to_gfn_cr3()` (`nsvm_hap_walk_L1_p2m`) requires nested HVM (off by default).
- `hap.c`: mixed reachability — `hap_track_dirty_vram` (`hap.c:54`) is reached by a stub domain via `XEN_DMOP_track_dirty_vram` (`dm.c:65`, `XSM_DM_PRIV`); the paging-mode, TLB-flush, and HAP pool alloc/free callbacks (`hap_alloc`, `hap_free`, `hap_alloc_p2m_page`, `hap_free_p2m_page`, `hap_make_monitor_table`, `hap_page_fault`, `hap_invlpg`, `hap_update_cr3`, `flush_vcpu`, `flush_tlb`, `hap_paging_get_mode`, `hap_update_paging_modes`, `hap_write_p2m_entry_post`, `hap_p2m_tlb_flush`, `hap_gva_to_gfn_real_mode`, `hap_p2m_ga_to_gfn_real_mode`) are reached by HVM/PVH qubes; the remaining 14 functions (`hap_enable_log_dirty`, `hap_disable_log_dirty`, `hap_clean_dirty_bitmap`, `hap_get_allocation`, `hap_set_allocation`, `hap_destroy_monitor_table`, `hap_domain_init`, `hap_enable`, `hap_final_teardown`, `hap_vcpu_teardown`, `hap_teardown`, `hap_domctl`, `hap_vcpu_init`, `hap_p2m_init`) are only reached from dom0-only `do_domctl` (`XSM_PRIV`), boot, or dom0-driven domain creation/teardown.
- `nested_ept.c`: `scope.tsv` classifies this file as `G`, which disagrees with the code under Qubes defaults. Its only two external entry points are `nept_get_ept_vpid_cap` (called from `nvmx_msr_read_intercept`, `vvmx.c:2326`, gated at `vvmx.c:2169` on `nestedhvm_enabled(d) && d->arch.cpuid->basic.vmx`) and `nept_translate_l2ga` (called from `nvmx_hap_walk_L1_p2m`, `vvmx.c:2356`, only in nested VMX guest mode). `nestedhvm_enabled(d)` checks `d->options & XEN_DOMCTL_CDF_nested_virt` (`nestedhvm.h:28`), which only dom0 can set at domain creation (`domain.c:597`; `HVM_PARAM_NESTEDHVM` returns `-EINVAL` in `hvm.c:4166`). Because Qubes OS does not set `XEN_DOMCTL_CDF_nested_virt` by default, no qube, stub domain, or driver domain reaches `nested_ept.c`.

## Bug-class checks

### a. Sizes, counts and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked `guest_walk.c:48, 78`: `top_gfn = _gfn(cr3 >> PAGE_SHIFT)` validated by `p2m_get_page_from_gfn`; PAE offset `cr3 & ~(PAGE_MASK | 31)` yields a 32-byte aligned offset in `0..4064`, so indexing 4 8-byte L3 entries stays within the 4096-byte mapped page.
- Checked `hap.c:65`: `DIV_ROUND_UP(nr_frames, BITS_PER_BYTE)` is bounded by `dm.c:51` (`nr_frames <= GB(1) >> PAGE_SHIFT = 262144`), so `size <= 32768` cannot overflow `unsigned int`.
- Checked `hap.c:88, 94, 110, 148, 156`: `begin_pfn + nr_frames` is not checked for `unsigned long` wraparound in `dm.c` or `hap.c`; traced into `change_type_range` (`p2m.c:852, 869, 877`, which clips `end = end_exclusive - 1` to `host_max_pfn` and returns when `start > end`) and `p2m_log_dirty_range` (`p2m.c:2211`, loop condition `pfn < begin_pfn + nr` executes 0 iterations on wraparound).
- Checked `hap.c:247, 268, 272, 287-288, 322-323, 332-336, 347-350, 363-364, 377-378`: `free_pages`, `total_pages`, and `p2m_pages` arithmetic; `hap_set_allocation` guards `pages < p2m_pages` against underflow; `hap_domctl:654` (`sc->mb << (20 - PAGE_SHIFT)`) is dom0-only (`XSM_PRIV`) and documented in XSA-409 (`22b20bd98c02`).
- Checked `hap.c:731`: `test_bit(v->vcpu_id, vcpu_bitmap)` uses Xen-assigned `v->vcpu_id < d->max_vcpus <= HVM_MAX_VCPUS` against either `NULL` or `hypercall_vpmask.mask` (`HVM_MAX_VCPUS` bits, `viridian.c:543`).
- Checked `hap.c:849, 858`: `gva >> PAGE_SHIFT` and `ga >> PAGE_SHIFT` produce at most 52-bit values and cannot collide with `INVALID_GFN` (`~0UL`).
- Checked `nested_ept.c:55, 134, 170`: shift widths `9 * (level - 1)` for `level` in `{2, 3}` and `EPT_L4_PAGETABLE_SHIFT - (4 - lvl) * 9` for `lvl` in `{1..4}` masked by `EPT_PAGETABLE_ENTRIES - 1` (`0..511`).
- Leads produced: None.

### b. Guest-controlled array indices without `array_index_nospec()` or `evaluate_nospec()`
- Checked all indexing operations across all six files: `guest_walk.c:78` (offset within guest's own page-table page, masked to page size), `hap.c:518-529, 603-608, 613-618` (dom0-only loops bounded by `MAX_EPTP`, `d->nr_altp2m`, `MAX_NESTEDP2M`), `hap.c:731` (Xen-assigned `v->vcpu_id`), and `nested_ept.c:156` (masked index `0..511` into guest's own EPT page, nestedhvm-only).
- No guest-controlled index into a Xen-owned secret or pointer table exists in this chunk.
- Leads produced: None.

### c. Guest memory double fetch; `copy_from_guest`, `copy_to_guest`, `__copy_*`, `guest_handle_okay`
- Checked `guest_walk.c:76-82`: maps top-level page table once and passes to `guest_walk_tables`, which copies each PTE once into `gw->l*e` and caches it via `hvmemul_read_cache`.
- Checked `hap.c:133`: `copy_to_guest(guest_dirty_bitmap, dirty_bitmap, size)` uses checked `copy_to_guest` from a private kernel buffer (`vzalloc` at `hap.c:68`); no `__copy_*` or unchecked handles exist in the chunk.
- Checked `nested_ept.c:156`: copies `lxp[ept_lvl_table_offset(l2ga, lvl)]` once into `gw->lxe[lvl]` and immediately unmaps `lxp` before validating.
- Leads produced: None.

### d. Locking, lock order, lock drops, RCU, vCPU/domain teardown races, use-after-free
- Checked `hap_track_dirty_vram` (`hap.c:72-158`) vs `hap_teardown` (`hap.c:578-642`) and `dm.c:54`: `dm_op` holds only an RCU read lock on `d`, `dm.c:54` checks `d->is_dying` outside `paging_lock(d)` and before `vzalloc(size)` (`hap.c:68`), and `hap_track_dirty_vram` omits a `d->is_dying` check inside `paging_lock(d)` (`hap.c:72-85`). Racing with `hap_teardown` (`hap.c:624-641`) allows reallocating `d->arch.hvm.dirty_vram.hap` after `hap_teardown` freed it and drained `total_pages` to 0, leaving it permanently leaked because `paging_final_teardown` (`paging.c:826`) skips `hap_teardown` when `total_pages == 0` and `hap_final_teardown` (`hap.c:543-557`) does not free `dirty_vram.hap`.
- Checked `hap_track_dirty_vram` (`hap.c:96, 119, 153`): `paging_lock(d)` is released before `domain_pause`/`p2m_enable_hardware_log_dirty`/`p2m_change_type_range`/`p2m_log_dirty_range`, allowing concurrent `XEN_DMOP_track_dirty_vram` callers on the same target to reorder `p2m_change_type_range` against `nr_frames == 0` teardown (target-domain logdirty type inconsistency only).
- Checked lock ordering against `mm-locks.h`: `hap_update_paging_modes` (`hap.c:790-791`) takes `get_gfn` (`p2m_lock`) before `paging_lock(d)` (`MM_LOCK_ORDER_paging = 64`); `hap_alloc_p2m_page` (`hap.c:282`) and `hap_free_p2m_page` (`hap.c:308`) use `paging_lock_recursive(d)`.
- Checked `hap_invlpg` (`hap.c:715-716`): reads `vcpu_nestedhvm(v).nv_p2m` twice in C syntax without `READ_ONCE()` while `nestedhvm_flushtlb_ipi` (`nestedhvm.c:90`) clears `nv_p2m` in IRQ context (only reachable when `nestedhvm_enabled(v->domain)` is configured, off under Qubes defaults).
- Checked `flush_tlb` (`hap.c:753-757`): `hvm_asid_flush_vcpu` writes `asid->generation = 0` via `write_atomic` before reading `v->dirty_cpu` and `v->is_running` without an explicit `smp_mb()` (intra-guest TLB shootdown ordering only).
- Leads produced: `X44-0117-02`.

### e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant map counts)
- Checked `guest_walk.c:49-95`: `top_page` reference from `p2m_get_page_from_gfn` is released via `put_page` on `p2m_is_paging` (line 56), `p2m_is_shared` (line 64), and post-walk (line 83); second lookup `page` (line 91) is released immediately at line 94 on all paths.
- Checked `nested_ept.c:153-158`: page reference acquired by `map_domain_gfn` is immediately released by `put_page(mfn_to_page(lxmfn))` at line 158 before any branch.
- Checked `hap.c:234-393`: HAP pool pages use `MEMF_no_owner` (zero refcount), and `hap_alloc`/`hap_free`/`hap_alloc_p2m_page`/`hap_free_p2m_page`/`hap_set_allocation` keep `free_pages`, `total_pages`, and `p2m_pages` balanced across live and dying-domain paths.
- Checked `hap.c:790, 811`: `get_gfn(d, cr3_gfn, &t)` is paired with `put_gfn(d, cr3_gfn)` on both normal and `goto unlock` paths.
- Leads produced: None.

### f. Error paths leaving state half-updated
- Checked `hap_track_dirty_vram` (`hap.c:69-162`): `dirty_bitmap` is always freed via `vfree` at `out:`; `paging_unlock(d)` is executed on `xzalloc` failure (`hap.c:80`). If `d->is_dying` races with `hap_teardown`, `d->arch.hvm.dirty_vram.hap` is left allocated and never freed (tracked under `X44-0117-02`).
- Checked `hap_enable` (`hap.c:473-540`): partial allocations on failure are cleaned up by caller's `paging_final_teardown` -> `hap_teardown` (dom0-only path).
- Checked `hap_update_paging_modes` (`hap.c:795-811`): `hap_make_monitor_table` OOM crashes `d` and jumps to `unlock:`, releasing `paging_lock` and `get_gfn`.
- Leads produced: `X44-0117-02`.

### g. Hypercall continuations and preemption
- Checked `hap_track_dirty_vram` (`hap.c:121-129`): invokes `domain_pause(d)` and `p2m_log_dirty_range(d, begin_pfn, nr_frames, dirty_bitmap)` (`p2m.c:2192-2218`), which acquires `p2m_lock(p2m)` and loops `nr_frames` times (up to `GB(1) >> PAGE_SHIFT = 262,144` per `dm.c:51`) calling `p2m_change_type_one` with no `hypercall_preempt_check()` or continuation (unlike `dm.c:426-438`, which yields every 256 GFNs). Additionally, a stub domain can register up to 64 `pinned_cacheattr_ranges` via `XEN_DMOP_pin_memory_cacheattr` (`mtrr.c:669`), causing `epte_get_entry_emt` to scan up to 64 list entries on each EPT write during the 262,144-PFN loop.
- Checked `hap_set_allocation` (`hap.c:385`), `hap_teardown` (`hap.c:606, 616, 621, 630`), and `hap_domctl` (`hap.c:656-659`): properly check `general_preempt_check()` / `*preempted` and use `hypercall_create_continuation` (all dom0-only).
- Checked `flush_tlb` (`hap.c:746`): loops only over `d->vcpu` (`<= d->max_vcpus`).
- Leads produced: `X44-0117-03`.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()` paths
- Checked `guest_walk.c:67-71, 116-124`: on `!top_page`, `hap_p2m_ga_to_gfn` clears only `PFEC_page_present` (line 69) and `PFEC_insn_fetch` (line 122), leaving synthetic `PFEC_implicit` (`1U << 18`) in `*pfec`. When reached via `hvmemul_linear_to_phys` (`emulate.c:896, 911`), `x86_emul_pagefault(pfec, ...)` passes bit 18 into `hvm_inject_event`, hitting `ASSERT(error_code == (uint16_t)error_code)` in `__vmx_inject_exception` (`vmx.c:2012`) and `ASSERT(!eventinj.ev || eventinj.ec == (uint16_t)eventinj.ec)` in `svm_inject_event` (`svm.c:1352`) in debug builds, and triggering `vmx_vmentry_failure()` -> `domain_crash()` in release VMX builds.
- Checked `guest_walk.c:53, 75, 97`: `ASSERT(p2m_is_hostp2m(p2m))` sits under `p2m_is_paging` (`CONFIG_MEM_PAGING` is disabled in Qubes); `ASSERT(mfn_valid(top_mfn))` is guaranteed by `get_page_from_mfn_and_type`.
- Checked `hap.c:238, 258, 289, 345, 376, 402, 583, 584, 633, 824`: all `ASSERT`s hold from caller invariants; `hap.c:421` (`hap_make_monitor_table` OOM) and `hap.c:699` (`hap_page_fault`) call `domain_crash(d)` affecting only the offending domain itself.
- Checked `nested_ept.c:64, 247, 271`: `BUG()` statements are unreachable by internal control flow (`lvl` is `4..1`; `nept_walk_tables` sets exactly one `NEPT_*_ENTRY_FLAG` and returns only 4 defined statuses) and gated behind disabled `nestedhvm`.
- Leads produced: `X44-0117-01`.

### i. Uninitialised data copied to a guest
- Checked `hap.c:68, 115, 127, 133`: `dirty_bitmap` is zero-allocated with `vzalloc(size)`, populated via `memset(..., 0xff, size)` or `p2m_log_dirty_range` bit-ORs, and copied with `copy_to_guest`. No other guest copies exist in the chunk.
- Leads produced: None.

### j. 32-bit compat translation; PV/HVM/PVH differences; state of other vCPUs
- Checked `dm.c:643` (`CHECK_dm_op_track_dirty_vram`): fixed-width fields (`uint64_t first_pfn; uint32_t nr; uint32_t pad`), and Qubes stubdoms are PV64 (`CONFIG_PV32` is off).
- Checked `guest_walk_2.c`, `guest_walk_3.c`, `guest_walk_4.c` instantiations of `guest_walk.c`: PVH and HVM share the same HAP walk paths; PV domains do not use HAP. Multi-vCPU races where another vCPU unmaps the CR3 page via `XENMEM_remove_from_physmap` can expose the `!top_page` path in `guest_walk.c:67-70` during an MMIO system-segment emulation replay (`X44-0117-01`).
- Checked `hap_track_dirty_vram`: pauses all vCPUs of `d` during PML enable/flush and `p2m_log_dirty_range`, and flushes TLBs across `d->dirty_cpumask` after `p2m_change_type_range`.
- Leads produced: `X44-0117-01`.

### k. XSM checks for stub domains and driver domains
- Checked `do_domctl` callers (`hap_enable_log_dirty`, `hap_disable_log_dirty`, `hap_clean_dirty_bitmap`, `hap_get_allocation`, `hap_set_allocation`, `hap_domctl`): all behind `xsm_domctl(XSM_PRIV)` (dom0-only under dummy XSM).
- Checked `dm_op` caller (`hap_track_dirty_vram`, `dm.c:363`): behind `xsm_dm_op(XSM_DM_PRIV, d)`, which grants a stub domain access to `XEN_DMOP_track_dirty_vram` on its own target HVM domain (not other domains), making `X44-0117-02` and `X44-0117-03` reachable from a compromised stub domain.
- Checked `nested_ept.c`: gated by `XEN_DOMCTL_CDF_nested_virt`, settable only by dom0 at domain creation.
- Leads produced: `X44-0117-02`, `X44-0117-03`.

### l. Chunk XSA history (`xsa-history.tsv`) — recurrence and completeness of past fixes
- **XSA-77 / XSA-97 (`95e6d8222468`, log-dirty preemption)**: Preemption was added to `paging_log_dirty_op`, `hap_set_allocation`, and `hap_teardown`, but `hap_track_dirty_vram` -> `p2m_log_dirty_range` (`hap.c:127`) still runs up to 262,144 `p2m_change_type_one` iterations under `p2m_lock` without preemption (`X44-0117-03`).
- **XSA-173 (`8b17648339ba`, `4c5d78a10dc8`, guest page-walk error codes / synthetic PFEC aliasing)**: Commit `4c5d78a10dc8` switched the normal walk-failure path in `hap_p2m_ga_to_gfn` (`guest_walk.c:114`) to `*pfec = gw.pfec` (which clears `PFEC_implicit` in `guest_walk_tables`), but left the `!top_page` early return (`guest_walk.c:67-70`) doing only `*pfec &= ~PFEC_page_present`, leaving synthetic `PFEC_implicit` (`1U << 18`) in `*pfec` (`X44-0117-01`).
- **XSA-248 (`ff2a793e15bb`, HAP page ownership)**: Verified `hap_set_allocation` uses `MEMF_no_owner`, `hap_alloc_p2m_page` asserts unowned/zero-count pages, and `hap_free_p2m_page` warns and clears unexpected owner/count. Fix is complete.
- **XSA-397 (`4f4db53784d9`, `XEN_DMOP_track_dirty_vram` racing without domctl lock)**: Commit `4f4db53784d9` stopped enabling global log-dirty from `hap_track_dirty_vram`, but `hap_track_dirty_vram` still lacks a `d->is_dying` check under `paging_lock(d)` and still races with `hap_teardown` (`hap.c:638`), leaking `struct hap_dirty_vram` (`X44-0117-02`).
- **XSA-409 (`22b20bd98c02`, paging mempool overflow)**: `arch_set_paging_mempool_size` (`paging.c:987`) checks 32-bit overflow; legacy `hap_domctl:654` remains dom0-only (`XSM_PRIV`).
- **XSA-410 (`1df52a270225`, defer root p2m removal in `hap_teardown`)**: Verified `hap_teardown` passes `remove_root = false` (`hap.c:605, 615, 620`) and `hap_final_teardown` passes `remove_root = true` (`hap.c:550, 555`). Fix is complete.
- **XSA-438 (`fb0ff49fe9f7`, PV top-level shadow reference release)**: `hap_update_cr3` returns `pagetable_null()` (`hap.c:726`); PV-shadow-specific issue does not recur in HAP.
- Leads produced: `X44-0117-01`, `X44-0117-02`, `X44-0117-03`.
