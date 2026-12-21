# Chunk X44-0117 Bug-Class Checklist

Scope audited (`trees/r44`):
- `xen/arch/x86/mm/hap/guest_walk.c:1-136`
- `xen/arch/x86/mm/hap/guest_walk_2.c:1-2`
- `xen/arch/x86/mm/hap/guest_walk_3.c:1-2`
- `xen/arch/x86/mm/hap/guest_walk_4.c:1-2`
- `xen/arch/x86/mm/hap/hap.c:1-905`
- `xen/arch/x86/mm/hap/nested_ept.c:1-275`

## a. Sizes, counts and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:48,77-81`): `top_gfn = _gfn(cr3 >> PAGE_SHIFT)` uses unsigned shift; for `GUEST_PAGING_LEVELS == 3` (PAE), line 78 advances `top_map` by `cr3 & ~(PAGE_MASK | 31)` (up to `0xfe0` = 4064 bytes) and passes `ga` unmasked to `guest_walk_tables_3_levels()`, where `guest_l3_table_offset(va)` expands to `l3_table_offset(va)` (`(va >> 30) & 511`, `guest_pt.h:174`, `page.h:198-199`) instead of masking to 4 PAE entries (`0..3`), causing an out-of-bounds read of up to 4064 bytes past `top_mfn` into physical page `top_mfn + 1` whenever `ga >= 4 GiB`.
- Checked `hap_update_paging_modes` (`hap.c:783,790,807`): computes 64-bit `unsigned long cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT`, whereas `vmx_load_pdptrs()` (`vmx.c:1641,1650`) truncates `guest_cr[3]` to `uint32_t`, causing a 64-bit vs 32-bit GFN mismatch when a guest retains upper `CR3[63:32]` bits entering 32-bit PAE mode.
- Checked `hap_track_dirty_vram` (`hap.c:65,88,94,110,148,156`): `nr_frames` is bounded to `GB(1) >> PAGE_SHIFT` (`262144`) in `dm.c:51`, so `size = DIV_ROUND_UP(nr_frames, BITS_PER_BYTE)` is at most 32768 bytes without overflow; however, `begin_pfn + nr_frames` has no 64-bit wrap-around check (absorbed by `start > end` in `p2m.c:877` and `pfn < begin_pfn + nr` in `p2m.c:2211`, though `dirty_vram->end_pfn < begin_pfn` is still stored).
- Checked `hap_get_allocation` (`hap.c:330-337`), `hap_set_allocation` (`hap.c:347-350`), `hap_domctl` (`hap.c:654`, `sc->mb << 8` 32-bit shift on dom0-only domctl, previously noted in XSA-409), `flush_vcpu` (`hap.c:731`, `v->vcpu_id < d->max_vcpus <= HVM_MAX_VCPUS`), `hap_gva_to_gfn_real_mode` / `hap_p2m_ga_to_gfn_real_mode` (`hap.c:849,858`, unsigned `>> PAGE_SHIFT` cannot produce `INVALID_GFN`).
- Checked `nested_ept.c`: `nept_rsv_bits_check` (`nested_ept.c:45-68`, shifts `9*(level-1)` for `level` in `2..3`, `1ull << paddr_bits` with `paddr_bits <= 52`), `ept_lvl_table_offset` (`nested_ept.c:132-136`, masked with `EPT_PAGETABLE_ENTRIES - 1 = 511` for `lvl` in `1..4`), and `nept_walk_tables` (`nested_ept.c:151-182`, `lvl` strictly in `4..1` indexing `gw->lxe[5]`).
- Leads produced: `X44-0117R2-01`, `X44-0117R2-02`, `X44-0117R2-07`.

## b. Guest-controlled array indices without array_index_nospec() or evaluate_nospec()
- Checked all indexing operations across `guest_walk.c`, `hap.c`, and `nested_ept.c`.
- `guest_walk.c:78` offsets `top_map` by `cr3 & 0xfe0` inside the guest's own PAE PDPT frame; the OOB read into `top_mfn + 1` in `guest_walk_tables_3_levels()` is a direct architectural bounds defect rather than speculative-only bypass (`X44-0117R2-02`).
- `hap.c:495,518,524,549,554,603,613` iterate over fixed/internal counts (`MAX_NESTEDP2M`, `MAX_EPTP`, `d->nr_altp2m`). `hap.c:731` (`flush_vcpu`) indexes `vcpu_bitmap` by `v->vcpu_id` from `for_each_vcpu(d, v)`. `hap.c:650` (`hap_domctl`) switches on dom0-only `sc->op`.
- `nested_ept.c:156` indexes `lxp[ept_lvl_table_offset(l2ga, lvl)]` (masked `& 511`) within a single mapped guest EPT table page.
- Leads produced: none.

## c. Guest memory read twice (double fetch), unchecked guest handles, copy_from_guest/copy_to_guest/__copy_*
- Checked `hap_track_dirty_vram` (`hap.c:133`): uses checked `copy_to_guest(guest_dirty_bitmap, dirty_bitmap, size)` after `dm.c:60` validates `DIV_ROUND_UP(nr_frames, BITS_PER_BYTE) <= buf->size`. No `__copy_*` calls in the chunk.
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:76-82`): delegates guest page-table reads to `guest_walk_tables()`, which caches entries via `hvmemul_read_cache`/`hvmemul_write_cache`; noted that `guest_handle_okay()` (`asm/guest_access.h:41-43`) evaluates to `true` for HVM/PVH (`paging_mode_external`), enabling hypercall address wrap-around past 4 GiB into `hap_p2m_ga_to_gfn_3_levels()`.
- Checked `nept_walk_tables` (`nested_ept.c:156-186`): reads each guest EPT entry once into `gw->lxe[lvl]` before validation and use (no double fetch).
- Leads produced: `X44-0117R2-02`.

## d. Locking: missing lock, wrong order, dropped lock, RCU, teardown races, use after free
- Checked lock ordering in `hap_update_paging_modes` (`hap.c:783,790-791,807-811`): acquires `p2m_lock(hostp2m)` (level 16) via `get_gfn()` on 64-bit `cr3_gfn`, then `paging_lock(d)` (level 64), then calls `hap_update_cr3(v, false)` -> `vmx_load_pdptrs(v)` (`vmx.c:1641,1650`), which resolves the 32-bit-truncated CR3 GFN with `P2M_ALLOC`; when that GFN is `p2m_populate_on_demand`, `p2m_pod_demand_populate()` acquires `pod_lock(p2m)` (level 48) under `paging_lock(d)` (level 64), violating `mm-locks.h:61-69` (`64 > 48`).
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:49,91`) called with `p2m = p2m_get_nestedp2m(v)` from `paging_gva_to_gfn()` (`p2m.c:1655-1657`): `p2m_get_page_from_gfn()` slow path (`p2m.c:414-416`) locks `p2m` (`nestedp2m`) via `get_gfn_type_access()` but unlocks `hostp2m` via `put_gfn(p2m->domain, ...)`.
- Checked `hap_track_dirty_vram` (`hap.c:72-85`) against `hap_teardown` (`hap.c:624-641`) and `paging_final_teardown` (`paging.c:826-832`): `dm.c:54` checks `d->is_dying` outside any lock while holding only `rcu_lock_remote_domain_by_id`; `hap_track_dirty_vram` does not re-check `d->is_dying` under `paging_lock(d)`, so a race with `hap_teardown()` allocates `d->arch.hvm.dirty_vram.hap` after `XFREE()` and `total_pages == 0`, leaking it permanently.
- Checked `hap_track_dirty_vram` (`hap.c:93-116,138-158`): drops `paging_lock(d)` at lines 96/153 before calling `p2m_change_type_range()`, allowing concurrent calls to reorder `rangeset_remove_range` and `rangeset_add_range` on `p2m->logdirty_ranges` (which has no `rangeset_limit` at `p2m.c:52`). Verified `dirty_vram` pointer is not dereferenced after `paging_unlock(d)` (no UAF).
- Checked `hap_alloc_p2m_page` (`hap.c:282`) and `hap_free_p2m_page` (`hap.c:308`): `paging_lock_recursive(d)` (level 64) under `p2m_lock` (level 16) follows lock order. Checked `hap_invlpg` (`hap.c:715-716`): `nv_p2m` is vCPU-local. Checked `flush_tlb` (`hap.c:737-766`): per-CPU `flush_cpumask` only used in hypercall context, `read_atomic(&v->dirty_cpu)` verified online via `v->is_running`.
- Leads produced: `X44-0117R2-01`, `X44-0117R2-05`, `X44-0117R2-06`, `X44-0117R2-07`.

## e. Reference counts: get_page/put_page, get_domain/put_domain, rcu_lock_domain, leaks/underflows
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:49-95`): `top_page` reference released on paging (`line 56`), shared (`line 64`), and normal (`line 83`) paths; target `page` reference released immediately at `line 94`.
- Checked `hap_alloc`, `hap_free`, `hap_alloc_p2m_page`, `hap_free_p2m_page`, `hap_set_allocation`, `hap_make_monitor_table`, `hap_destroy_monitor_table`, `hap_vcpu_teardown`, `hap_teardown`, `hap_final_teardown` (`hap.c:234-642`): `free_pages`, `total_pages`, and `p2m_pages` transitions balance on all allocation, free, OOM, and dying paths; `hap_free_p2m_page` guards unexpected owner/count (`hap.c:311-321`).
- Checked `hap_track_dirty_vram` (`hap.c:68,160`): `dirty_bitmap` always freed via `vfree` at `out:`; `dirty_vram.hap` heap allocation leaks in the teardown race (`X44-0117R2-06`).
- Checked `nept_walk_tables` (`nested_ept.c:153-158`): every non-NULL `map_domain_gfn()` result is immediately paired with `unmap_domain_page(lxp)` and `put_page(mfn_to_page(lxmfn))`.
- Leads produced: `X44-0117R2-06`.

## f. Error paths that leave state half-updated (or violate write/access invariants)
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:67-71,116-124`): on `!top_page`, `*pfec` only clears `PFEC_page_present` (and conditionally `PFEC_insn_fetch`), leaving the synthetic input flag `PFEC_implicit` (`1U << 18 = 0x40000`) set in `*pfec`, unlike the normal `!walk_ok` path which overwrites `*pfec = gw.pfec` (`line 114`).
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:49-83`): does not check `p2m_is_readonly(p2mt)` / `p2m_is_discard_write(p2mt)` / `p2mt == p2m_ioreq_server` (or `p2m_is_foreign(p2mt)`) before mapping `top_page` writable via `map_domain_page(top_mfn)` and invoking `guest_walk_tables()`, allowing `set_ad_bits()` (`mm/guest_walk.c:478,494`) to execute `cmpxchg` writing `_PAGE_ACCESSED` / `_PAGE_DIRTY` directly into read-only `p2m_ram_ro` or write-protected `p2m_ioreq_server` pages.
- Checked `hap_enable` (`hap.c:477-539`), `hap_update_paging_modes` (`hap.c:799-811`), `hap_teardown` (`hap.c:606-641`): locks and pause counts unwind cleanly on all error/preemption paths.
- Leads produced: `X44-0117R2-03`, `X44-0117R2-04`.

## g. Hypercall continuations and preemption
- Checked `hap_track_dirty_vram` (`hap.c:103,110,121-129,156`): under `domain_pause(d)` and `p2m_lock(p2m)`, calls `p2m_log_dirty_range()` (`p2m.c:2192-2218`), which iterates up to `GB(1) >> PAGE_SHIFT = 262144` GFNs calling `p2m_change_type_one()` per frame with no `hypercall_preempt_check()`, and calls `p2m_change_type_range()` up to twice for 262144 GFNs with no preemption.
- Checked `hap_set_allocation` (`hap.c:385-389`), `hap_teardown` (`hap.c:606,616,621,630`), and `hap_domctl` (`hap.c:656-659`): properly check `general_preempt_check()` / `*preempted` and create continuations.
- Leads produced: `X44-0117R2-08`.

## h. ASSERT()-only checks, and guest-reachable BUG(), BUG_ON(), domain_crash(), panic()
- Checked `hap_update_paging_modes` (`hap.c:783,790-791,807`): reaches `_check_lock_level()` -> unconditional release-build `BUG()` (`mm-locks.h:68`) when `vmx_load_pdptrs()` invokes `p2m_pod_demand_populate()` -> `pod_lock(p2m)` under `paging_lock(d)`.
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:67-71`): unmasked `PFEC_implicit` reaches `__vmx_inject_exception()` (`vmx.c:2012-2013`), hitting `ASSERT(error_code == (uint16_t)error_code)` in debug builds and `VMX_INSN_INVALID_CONTROL_STATE` -> `vmx_vmentry_failure()` -> `domain_crash()` (`vmcs.c:1849`) in release builds.
- Checked `hap_p2m_ga_to_gfn` (`guest_walk.c:53,75,97`): `ASSERT(p2m_is_hostp2m(p2m))` sits behind `p2m_is_paging(p2mt)` (`CONFIG_MEM_PAGING` disabled in `r44`); `ASSERT(mfn_valid(top_mfn))` is guaranteed by `p2m_get_page_from_gfn`.
- Checked `hap_make_monitor_table` (`hap.c:421`) and `hap_page_fault` (`hap.c:699`): `domain_crash(d)` only terminates the calling guest domain.
- Checked `hap_write_p2m_entry_post` (`hap.c:824`): `ASSERT_UNREACHABLE()` has a safe synchronous `guest_flush_tlb_mask()` fallback, and all `write_p2m_entry()` callers hold `p2m_lock` (`defer_flush > 0`).
- Checked `nested_ept.c:64,247,271`: all three `BUG()` paths are unreachable (`lvl` strictly `4..1`, `nept_walk_tables` sets exactly one of bits 9..11 on `EPT_TRANSLATE_SUCCEED` and returns only the 4 handled enum values).
- Leads produced: `X44-0117R2-01`, `X44-0117R2-03`.

## i. Data copied to a guest that was not fully initialised
- Checked `hap_track_dirty_vram` (`hap.c:68,115,127,133`): `dirty_bitmap` is zero-allocated via `vzalloc(size)`, populated either by `memset(..., 0xff, size)` or bit-sets in `p2m_log_dirty_range()`, and copied with exact `size`.
- Checked `hap_alloc` (`hap.c:249`): zeroes every allocated pool frame via `clear_domain_page()`.
- Checked `hap_domctl` (`hap.c:662,665`): only assigns scalar `sc->mb` (dom0-only).
- Leads produced: none.

## j. 32-bit compat translation; PV, HVM and PVH differences; state of other vCPUs
- Checked `guest_walk_{2,3,4}.c` + `hap/guest_walk.c`: 3-level PAE (`GUEST_PAGING_LEVELS == 3`) interacts with 64-bit `ga` in HVM/PVH compat/native hypercalls (`guest_handle_okay` always true for external paging) and string emulation (`emulate.c:910`), producing the PAE `top_map` OOB read (`X44-0117R2-02`).
- Checked `hap_update_paging_modes` (`hap.c:783`): 64-bit `guest_cr[3]` retained across transition from 64-bit long mode to 32-bit PAE triggers the PoD lock-order `BUG()` (`X44-0117R2-01`) on both HVM and PVH domains with PoD active.
- Checked `compat_dm_op` (`dm.c:643,657`): `CHECK_dm_op_track_dirty_vram` enforces layout parity (`first_pfn` 64-bit, `nr` 32-bit).
- Checked `v != current` callers: `gdbsx.c:37` (dom0 debugger only) for `hap_p2m_ga_to_gfn`; `hvm_vcpu_reset_state` (`hvm.c:4030`) and `arch_set_info_hvm_guest` (`hvm/domain.c:317`) for `hap_update_paging_modes` operate only on `!v->is_initialised` down vCPUs under `domain_lock(d)`.
- Leads produced: `X44-0117R2-01`, `X44-0117R2-02`.

## k. XSM: privileged operations reachable by a stub domain or driver domain
- Checked `hap_track_dirty_vram` (`hap.c:54`): reached via `XEN_DMOP_track_dirty_vram` (`dm.c:363`, `xsm_dm_op(XSM_DM_PRIV, d)`), which is intentionally permitted to a PV64 stub domain targeting its HVM domain under Qubes dummy XSM policy; exposes the teardown leak, concurrent range race, and unpreempted 262,144-page loop (`X44-0117R2-06`, `X44-0117R2-07`, `X44-0117R2-08`).
- Checked `hap_enable_log_dirty`, `hap_disable_log_dirty`, `hap_clean_dirty_bitmap`, `hap_get_allocation`, `hap_domctl`: all gated by `xsm_domctl(XSM_PRIV, d, &op)` (`do_domctl` and `do_paging_domctl_cont` at `paging.c:746`), restricting them to dom0.
- Checked `hap_domain_init`, `hap_enable`, `hap_vcpu_init`, `hap_p2m_init`: domain/vCPU creation only (`XSM_PRIV` / boot).
- Leads produced: `X44-0117R2-06`, `X44-0117R2-07`, `X44-0117R2-08`.

## l. Chunk XSA history: completeness of past fixes and recurrence of same bug classes
- `XSA-173` (`4c5d78a10dc8`, `8b17648339ba` on `guest_walk.c`, `hap.c`, `nested_ept.c`): replaced overloaded pagewalk return codes with a boolean plus architectural `gw.pfec` to prevent synthetic PFEC bits leaking out of pagewalks. Checked `hap_p2m_ga_to_gfn`: fix is incomplete at `guest_walk.c:67-71`, where `!top_page` bypasses `gw.pfec` and leaves synthetic `PFEC_implicit` (`1U << 18`) unmasked (`X44-0117R2-03`).
- `XSA-397` (`4f4db53784d9` on `hap.c`): removed `paging_log_dirty_enable()` from `hap_track_dirty_vram()` to stop racing dom0 `XEN_DOMCTL_SHADOW_OP_OFF` without `domctl_lock`. Checked `hap_track_dirty_vram`: still omits a locked `d->is_dying` check under `paging_lock(d)` against `hap_teardown()` (`X44-0117R2-06`) and still drops `paging_lock(d)` before `p2m_change_type_range()` (`X44-0117R2-07`).
- `XSA-77` / `XSA-97` (`95e6d8222468` on `hap.c`): made log-dirty domctl bitmap inspection/freeing preemptible for guest/stubdom-controllable loop counts. Checked `hap_track_dirty_vram` -> `p2m_log_dirty_range`: still loops up to 262,144 pages calling `p2m_change_type_one()` without preemption (`X44-0117R2-08`).
- `XSA-248` (`ff2a793e15bb` on `hap.c`): HAP pool pages allocated with `MEMF_no_owner` (`hap.c:357`), verified at `hap.c:289,311`.
- `XSA-409` (`22b20bd98c02` on `hap.c`): introduced `arch_{get,set}_paging_mempool_size` alongside legacy `hap_domctl` (dom0-only).
- `XSA-410` (`1df52a270225` on `hap.c`): `hap_teardown` keeps root PTs (`remove_root=false` at `hap.c:605,615,620`) and `hap_final_teardown` removes them (`remove_root=true` at `hap.c:550,555`); `hap_final_teardown` does not free `d->arch.hvm.dirty_vram.hap` (`X44-0117R2-06`).
- `XSA-438` (`fb0ff49fe9f7` on `hap.c`): `hap_update_cr3` returns `pagetable_null()`, verified intact.
- Leads produced: `X44-0117R2-03`, `X44-0117R2-06`, `X44-0117R2-07`, `X44-0117R2-08`.

## Verification of scope.tsv reachability note
- `scope.tsv` notes for all six files: `memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`.
- Corrections from code and Qubes config inspection:
  1. **PoD is enabled by default for HVM qubes with memory balancing (and PVH qubes without `memory-hotplug`):** `qubes-core-admin/qubes/vm/qubesvm.py:2488-2489` disables `use_memory_hotplug` for all HVM qubes, `templates/libvirt/xen.xml:10-19` sets `<memory>{{ vm.maxmem }}</memory>` (default 4000 MiB) > `<currentMemory>{{ vm.memory }}</currentMemory>` (default 400 MiB) for HVM qubes without PCI passthrough, and `tools/libs/guest/xg_dom_x86.c:1369-1370` enables `XENMEMF_populate_on_demand` whenever `nr_pages > target_pages`.
  2. **Entry surfaces:** `hap/guest_walk.c` and `hap/hap.c` are primarily reached via HVM/PVH VM-exits (CR0/CR3/CR4/EFER writes, instruction emulation, `hvm_copy_*`), `HVMOP_flush_tlbs` / Viridian flush hypercalls, and PV64 stub-domain `XEN_DMOP_track_dirty_vram` (`dm.c:459`), whereas `hap/nested_ept.c` is unreachable under Qubes defaults (`templates/libvirt/xen.xml:25-27` disables `vmx` and `svm`).
