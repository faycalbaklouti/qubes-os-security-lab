# Bug-Class Checklist: X44-0117 (r44)

Scope covered: `xen/arch/x86/mm/hap/guest_walk.c:1-136`, `xen/arch/x86/mm/hap/guest_walk_2.c:1-2`, `xen/arch/x86/mm/hap/guest_walk_3.c:1-2`, `xen/arch/x86/mm/hap/guest_walk_4.c:1-2`, `xen/arch/x86/mm/hap/hap.c:1-905`, `xen/arch/x86/mm/hap/nested_ept.c:1-275`.

## a. Sizes, counts and indices from a guest
- `guest_walk.c:48,78`: checked `cr3 >> PAGE_SHIFT` and PAE in-page offset `cr3 & ~(PAGE_MASK | 31)` (bounded to `0xfe0`, so 4 x 8-byte PDPTEs remain within the 4 KiB page). Noted that for 3-level PAE guests `hap_gva_to_gfn_3_levels` passes full 64-bit `guest_cr[3]` rather than truncating bits 63:32, causing guest-only translation divergence if upper bits are set.
- `hap.c:65,88,94,110,148,156`: checked `DIV_ROUND_UP(nr_frames, BITS_PER_BYTE)` (capped in `dm.c:51` at `GB(1) >> PAGE_SHIFT` = 262,144 -> 32 KiB) and `begin_pfn + nr_frames` wraparound (unchecked in `dm.c` and `hap.c`, but both `change_type_range` at `p2m.c:869-878` and `p2m_log_dirty_range` at `p2m.c:2211` terminate without looping when `end < start`).
- `hap.c:335-336,347-350,654`: checked `hap_get_allocation`, `hap_set_allocation` saturation (`pages < p2m_pages`), and `hap_domctl` `sc->mb << (20 - PAGE_SHIFT)` (dom0-only domctl).
- `hap.c:783`: checked `cr3_gfn = v->arch.hvm.guest_cr[3] >> PAGE_SHIFT` against `vmx_load_pdptrs` (`vmx.c:1641`), which truncates `cr3` to `uint32_t`.
- `hap.c:849,858`: checked `(paddr_t)gva >> PAGE_SHIFT` and `ga >> PAGE_SHIFT` (cannot alias `INVALID_GFN`).
- `nested_ept.c:26-27,55,134-135,170-177`: checked `EPT_MUST_RSV_BITS`, `1ull << (9 * (level - 1))` for `level` in 2..3, `ept_lvl_table_offset` (`& 511` for `lvl` in 1..4), and superpage GFN mask arithmetic.
- Leads produced: `X44-0117R-01`.

## b. Guest-controlled array indices without speculation hardening
- Audited every `[...]` indexing expression in `guest_walk.c`, `hap.c`, and `nested_ept.c`.
- `guest_walk.c:31`, `hap.c:723,783`: constant index `[3]` into `guest_cr[]`/`hw_cr[]`.
- `hap.c:497,520-521,526,550,555,605,615`: loop indices bounded by `MAX_NESTEDP2M`, `MAX_EPTP`, and `d->nr_altp2m` in dom0 init/teardown paths.
- `nested_ept.c:156,160-186,227-251`: `gw->lxe[lvl]` uses constant/loop `lvl` in 0..4; `lxp[ept_lvl_table_offset(l2ga, lvl)]` masks the index with `& (EPT_PAGETABLE_ENTRIES - 1)` (`& 0x1ff`) over a 512-entry 4 KiB table, so no branch-guarded array bounds check exists to bypass speculatively.
- Leads produced: none.

## c. Guest memory double fetches and guest copy handles
- `guest_walk.c:76-82`: maps `top_mfn` once and passes `top_map` to `guest_walk_tables()` (which caches PTE reads via `hvmemul_read_cache`/`hvmemul_write_cache`).
- `hap.c:133`: `copy_to_guest(guest_dirty_bitmap, dirty_bitmap, size)` uses a checked `XEN_GUEST_HANDLE(void)` whose `buf->size` was validated against `DIV_ROUND_UP(nr_frames, BITS_PER_BYTE)` in `dm.c:60`; `dirty_bitmap` is a private hypervisor `vzalloc` buffer.
- `nested_ept.c:153-158`: each L1 EPT entry `lxp[offset]` is read once into local `gw->lxe[lvl]` before unmapping and validating.
- Leads produced: none.

## d. Locking, lock order, RCU, and teardown races
- `hap.c:72-158` (`hap_track_dirty_vram`): checked `paging_lock(d)` release at lines 96, 119, and 153 before `domain_pause(d)`, `p2m_enable_hardware_log_dirty(d)`, `p2m_change_type_range()`, and `p2m_log_dirty_range()`; checked concurrency between two `XEN_DMOP_track_dirty_vram` calls and between `hap_track_dirty_vram` (under RCU in `do_dm_op`) and `hap_teardown` (`hap.c:578-642`) / `hap_final_teardown` (`hap.c:543-557`) / `paging_final_teardown` (`paging.c:826`).
- `hap.c:187-189,206-208,238,258,282-298,308-326,345,475-483,564-575,624-641,653-655`: checked `paging_lock` / `paging_lock_recursive` pairing and lock order (`p2m_lock` 16 -> `paging_lock` 64) on all paths.
- `hap.c:715-716` (`hap_invlpg`): verified `vcpu_nestedhvm(v).nv_p2m` is only modified on `current` (or during vCPU init/reset), so no cross-vCPU TOCTOU.
- `hap.c:780-812` (`hap_update_paging_modes`): checked lock hierarchy `get_gfn` (`p2m_lock` 16) -> `paging_lock` (64) -> `hap_update_cr3` -> `vmx_load_pdptrs` -> `get_page_from_gfn(..., P2M_ALLOC)` -> `pod_lock` (48) / `page_alloc_lock` (56); and checked `p2m_lock` -> `paging_lock` -> `vmx_vmcs_enter(v)` (`vcpu_pause(v)` + `v->arch.hvm.vmx.vmcs_lock`) vs reverse `vmcs_lock` -> `p2m_read_lock`/`p2m_lock` paths (`traps.c:948,964`, `vmx.c:1695,1868`, `p2m-ept.c:1389,1414`, `vmcs.c:1114,1376`).
- Leads produced: `X44-0117R-01`, `X44-0117R-02`, `X44-0117R-03`, `X44-0117R-05`.

## e. Reference counts and memory allocation/free balance
- `guest_walk.c:49-94`: verified `top_page` is released with `put_page` on `p2m_is_paging`, `p2m_is_shared`, and normal paths (`top_map` always unmapped), and leaf `page` is put at line 94.
- `hap.c:68,78,149,160,638`: verified `dirty_bitmap` is always freed via `vfree` at `out:`; found `dirty_vram` (`d->arch.hvm.dirty_vram.hap`) can leak permanently on teardown race because `hap_track_dirty_vram` lacks a locked `d->is_dying` check and `hap_final_teardown` does not free it; found `p2m->logdirty_ranges` `rangeset` nodes can leak unboundedly under concurrent range updates.
- `hap.c:234-393,404-432,476-533,543-642`: verified `free_pages`, `total_pages`, `p2m_pages`, `freelist`, monitor tables, and altp2m xenheap pages are balanced across alloc, free, error, and teardown paths.
- `hap.c:790,811`: verified `get_gfn` and `put_gfn` are paired on both normal and `goto unlock` paths.
- `nested_ept.c:153-158`: verified `map_domain_gfn` is paired with `unmap_domain_page` and `put_page(mfn_to_page(lxmfn))` on every non-NULL iteration.
- Leads produced: `X44-0117R-02`, `X44-0117R-03`.

## f. Error paths leaving state half-updated
- `hap.c:75-116,138-158`: checked `xzalloc` failure (returns `-ENOMEM` cleanly), `copy_to_guest` failure (still updates tracking state; no leak), and concurrent range-change/stop reordering leaving `p2m->logdirty_ranges` and P2M `p2m_ram_logdirty` entries out of sync with `d->arch.hvm.dirty_vram.hap`.
- `hap.c:476-533` (`hap_enable`): checked partial allocation failures (`p2m_alloc_table`, `altp2m_eptp`, `altp2m_visible_eptp`); cleaned up by `arch_domain_create` -> `paging_final_teardown` -> `hap_teardown`/`hap_final_teardown`.
- `hap.c:790-807` (`hap_update_paging_modes`): checked `hap_make_monitor_table` returning `INVALID_MFN` (jumps to `unlock:`, leaving `monitor_table` null while `domain_crash(d)` was invoked); found `(void)get_gfn(d, cr3_gfn, &t)` at line 790 ignores PoD/fork allocation failure and proceeds into `paging_lock(d)` and `vmx_load_pdptrs`.
- Leads produced: `X44-0117R-01`, `X44-0117R-02`.

## g. Hypercall continuations and preemption
- `hap.c:103,110,127,156` (`hap_track_dirty_vram`): checked work performed per `XEN_DMOP_track_dirty_vram` hypercall; `dm.c:51` allows `nr_frames` up to 262,144 (1 GiB), and `p2m_log_dirty_range` (`p2m.c:2209-2215`) iterates `nr_frames` times calling `p2m_change_type_one` under `domain_pause(d)` and `p2m_lock(p2m)` with no preemption or hypercall continuation (likewise `p2m_change_type_range` has no preemption).
- `hap.c:385-389` (`hap_set_allocation`), `hap.c:605-631` (`hap_teardown`), `hap.c:654-662` (`hap_domctl`): checked preemption flags and continuation creation (`__HYPERVISOR_domctl`, dom0 only).
- `hap.c:746-766` (`flush_tlb`): bounded by `d->max_vcpus` (`for_each_vcpu`) plus one synchronous `on_selected_cpus` IPI.
- Leads produced: `X44-0117R-04`.

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, and panic paths
- `guest_walk.c:53,75,97`: `ASSERT(p2m_is_hostp2m(p2m))` (unreachable with `CONFIG_MEM_PAGING` off and never true for nestedp2m) and `ASSERT(mfn_valid(top_mfn))` (guaranteed by `p2m_get_page_from_gfn`).
- `hap.c:238,258,289,345,376,402,583,584,633,824`: checked every `ASSERT` and `ASSERT_UNREACHABLE`; line 824 has a safe release fallback (`guest_flush_tlb_mask`). Line 633 (`ASSERT(d->arch.paging.total_pages == 0)`) holds because all vCPU monitor tables were torn down at lines 587-588 before draining freelist.
- `hap.c:421,699`: `domain_crash(d)` affects only the guest domain itself.
- `hap.c:790-807` -> `mm-locks.h:68`: `_check_lock_level()` executes `BUG()` (present in release builds, not an `ASSERT`) on lock-order violation (`paging` 64 > `pod` 48 or `page_alloc` 56).
- `nested_ept.c:64,247,271`: `BUG()` paths checked; `level` is strictly 1..4 from `nept_walk_tables`, `EPTE_FLAG_MASK` (`0x7f`) prevents guest-forged size bits 9..11, and `nept_walk_tables` returns only the four handled `EPT_TRANSLATE_*` values.
- Leads produced: `X44-0117R-01`.

## i. Uninitialized data copied to a guest
- `hap.c:68,115,127,133`: `dirty_bitmap` is zero-allocated with `vzalloc(size)`, filled with `0xff` on range change or bit-set by `p2m_log_dirty_range`, and copied for exactly `size` bytes; no uninitialized bytes or padding leak.
- `hap.c:662,665`: `hap_domctl` writes only `sc->mb` (dom0-only domctl).
- `nested_ept.c:97-106,221,251-265`: local `caps` initialized to 0; output pointers `*l1gfn`, `*p2m_acc`, `*exit_qual`, `*exit_reason` explicitly set on each return branch.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and foreign vCPU state
- Checked `guest_walk_2.c`, `guest_walk_3.c`, `guest_walk_4.c` instantiations of `guest_walk.c`, and 32-bit PAE vs 64-bit long mode handling in `hap_update_paging_modes` (`hap.c:783`) vs `vmx_load_pdptrs` (`vmx.c:1641`).
- Checked foreign vCPU paths (`v != current`) in `hap_update_paging_modes` (`hvm/domain.c:317` via `VCPUOP_initialise`, `hvm.c:4030` via LAPIC SIPI -> `hvm_vcpu_reset_state`), where `vmx_vmcs_enter(v)` pauses `v` and acquires `v->arch.hvm.vmx.vmcs_lock` while `p2m_lock` and `paging_lock` are held.
- Checked `hap_gva_to_gfn_3_levels` (`guest_walk.c:31,48`): uses 64-bit `v->arch.hvm.guest_cr[3]` in 32-bit PAE mode rather than `(uint32_t)cr3` as `vmx_load_pdptrs` does (guest-only emulation inaccuracy, no host impact).
- Checked `XEN_DMOP_track_dirty_vram` compat translation (`dm.c:643` `CHECK_dm_op_track_dirty_vram`).
- Leads produced: `X44-0117R-01`, `X44-0117R-05`.

## k. XSM checks for stub domains and driver domains
- Checked `XEN_DMOP_track_dirty_vram` (`dm.c:363`): gated by `xsm_dm_op(XSM_DM_PRIV, d)`, permitting a stub domain to target only its own HVM domain `d`.
- Checked `XEN_DOMCTL_shadow_op` (`hap_domctl`, `hap_enable_log_dirty`, `hap_disable_log_dirty`, `hap_clean_dirty_bitmap`, `hap_get_allocation`, `hap_set_allocation`): all gated by `do_domctl` -> `xsm_domctl(XSM_PRIV)` (dom0 only; inaccessible to stub or driver domains).
- Checked `HVMOP_flush_tlbs` (`hap.c:735` `flush_tlb`): operates strictly on `current->domain`.
- Leads produced: none (stub domain access to `hap_track_dirty_vram` is intentional by XSM policy; defects in `hap_track_dirty_vram` are tracked under classes d, e, f, g).

## l. Chunk XSA history re-check
- `XSA-77` / `XSA-97` (`95e6d8222468`, log-dirty preemption): verified `hap_set_allocation`, `hap_teardown`, and `hap_domctl` carry preemption checks, while `hap_track_dirty_vram` (`hap.c:110,127`) still performs up to 262,144 non-preemptible P2M operations per stubdom DMOP (`X44-0117R-04`).
- `XSA-173` (`8b17648339ba`, `4c5d78a10dc8`, pagewalk / GFN width): verified `guest_walk.c` and `nested_ept.c` use `bool walk_ok`, `gw.pfec`, and `PFEC_page_paged` cleanly without error-code aliasing.
- `XSA-248` (`ff2a793e15bb`, HAP P2M page ownership): verified `hap_alloc_p2m_page` (`hap.c:289`) and `hap_free_p2m_page` (`hap.c:311-321`) keep HAP pool pages unowned with zero count.
- `XSA-397` (`4f4db53784d9`, `hap_track_dirty_vram` race with log-dirty domctls): fix stopped calling `paging_log_dirty_enable`, but left `hap_track_dirty_vram` dropping `paging_lock(d)` before `p2m_change_type_range()` (`X44-0117R-02`) and lacking a locked `d->is_dying` check against `hap_teardown()` (`X44-0117R-03`).
- `XSA-409` (`22b20bd98c02`, paging mempool size hypercalls): verified `hap_set_allocation` / `arch_set_paging_mempool_size` overflow and alignment checks.
- `XSA-410` (`1df52a270225`, `5b44a61180f`, root P2M preservation during `hap_teardown` and `INVALID_MFN` handling in `hap_update_paging_modes`): verified `hap_update_paging_modes` (`hap.c:799-800`) checks `INVALID_MFN` and `hap_teardown` passes `remove_root=false`, while `hap_update_paging_modes` still fails to keep `cr3_gfn` and failure handling aligned with `vmx_load_pdptrs` (`X44-0117R-01`, `X44-0117R-05`).
- `XSA-438` (`fb0ff49fe9f7`, `hap_update_cr3` return type): verified `hap_update_cr3` returns `pagetable_null()`.
- Leads produced: `X44-0117R-01`, `X44-0117R-02`, `X44-0117R-03`, `X44-0117R-04`, `X44-0117R-05`.
