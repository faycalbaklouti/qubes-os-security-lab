# Bug-Class Checklist — Chunk `X43-0040` (`xen/arch/x86/mm.c:2894-4366`, tree `r43`)

All line numbers refer to `/srv/lanes/xenwave/trees/r43/xen/arch/x86/mm.c` unless another file is named.

## a. Sizes, counts, and indices from a guest
- `_get_page_type` (`:2908-2916`): checked `nx = x + 1` overflow guard `(nx & PGT_count_mask) == 0`; prevents wrap into `PGT_non_coherent` (bit 55) or upper flag bits.
- `vcpumask_to_pcpumask` (`:3420-3449`): checked `vcpu_bias = offs * (is_native ? BITS_PER_LONG : 32)` against `d->max_vcpus` (`:3423`) and `vcpu_id = ffsl(vmask) - 1 + vcpu_bias` against `d->max_vcpus` (`:3442`). Architectural upper bound holds (`MAX_VIRT_CPUS` prevents `unsigned int` overflow on `offs * 64`), and `copy_from_guest_offset` scales `offs` by `sizeof(unsigned long)` (8) or `sizeof(unsigned int)` (4). Speculative indexing lacks nospec (see class b).
- `do_mmuext_op` (`:3486-3496`, `:3570`, `:3836-3850`, `:3982`): checked `MMU_UPDATE_PREEMPTED` bit 31 masking so `count <= 0x7fffffff`, `guest_handle_okay(uops, count)` (`array_access_ok` in `asm/x86_64/uaccess.h:54` checks `count < ~0UL / size`), `(op.cmd - MMUEXT_PIN_L1_TABLE) > (CONFIG_PAGING_LEVELS - 1)` for `op.cmd` in `0..3`, `MMUEXT_SET_LDT` `ents <= 8192` and page-aligned `__addr_ok(ptr)` (with per-page `__addr_ok(linear)` re-checked in `guest_get_eff_kern_l1e`, `pv/mm.h:26`), and `foreigndom` truncation to `domid_t` in `get_pg_owner`. `done += i` only writes back to guest `*pdone`.
- `do_mmu_update` (`:4028-4055`, `:4075`, `:4110-4111`, `:4138`, `:4233-4234`): checked `count` bit-31 stripping and `guest_handle_okay(ureqs, count)`, `pt_dom = foreigndom >> 16` with `pt_dom - 1` (`0..65534`), `cmd = req.ptr & 7`, `req.ptr -= cmd` (cannot underflow), `gmfn = req.ptr >> PAGE_SHIFT`, and page-offset arithmetic `(req.ptr & ~PAGE_MASK)` producing 8-byte aligned offsets `0..4088` inside mapped `va`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `vcpumask_to_pcpumask` (`:3439-3448`): checked `d->vcpu[vcpu_id]` after `if ( (vcpu_id >= d->max_vcpus) ) return 0;`. Unlike `domain_vcpu()` (`xen/include/xen/sched.h:1045-1051`), which applies `array_index_nospec(vcpu_id, d->max_vcpus)` for every other guest-indexed `d->vcpu[]` lookup, `vcpumask_to_pcpumask` indexes `d->vcpu[vcpu_id]` directly and immediately reads `v->dirty_cpu` and writes `pmask` via `__cpumask_set_cpu(cpu, pmask)`.
- `do_mmu_update` (`:4048`): `pt_owner->vcpu[0]` uses constant index `0` after `!pt_owner->vcpu`.
- `new_guest_cr3` (`:3382`): `idle_vcpu[curr->processor]` uses host CPU id.
- Leads produced: `X43-0040-03`.

## c. Guest memory double fetch and guest copy helpers
- `vcpumask_to_pcpumask` (`:3426-3433`): uses checked `copy_from_guest_offset` once per word into stack local `vmask` before bit iteration.
- `do_mmuext_op` (`:3490`, `:3495`, `:3522`, `:3983`): validates `guest_handle_okay(uops, count)` before `__copy_from_guest(&op, uops, 1)` into stack local `op`; uses checked `copy_from_guest`/`copy_to_guest` for `pdone`. Checked continuation re-fetch of `uops[i]` across `-ERESTART` in `MMUEXT_PIN_L*_TABLE`, `MMUEXT_UNPIN_TABLE`, `MMUEXT_NEW_BASEPTR`, and `MMUEXT_NEW_USER_BASEPTR`: each leaves `guest_table`/`guest_table_user`/`old_guest_table`/`PGT_partial` consistent if guest mutates `uops[i]` before retry.
- `do_mmu_update` (`:4032`, `:4037`, `:4069`, `:4362`): validates `guest_handle_okay(ureqs, count)` before `__copy_from_guest(&req, ureqs, 1)` into stack local `req`; uses checked `copy_from_guest`/`copy_to_guest` for `pdone`.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- `_get_page_type` (`:2905-3011`, `:3106-3134`): checked `cmpxchg` serialization and validate-lock exclusivity. Found non-atomic `page->u.inuse.type_info |= PGT_validated;` (`:3123`) races with atomic `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` in `get_page_from_l1e()` (`:1031`), which runs without acquiring a type reference when `l1e_owner != pg_owner && paging_mode_external(pg_owner)`. Checked `:3113` (`type_info &= ~PGT_non_coherent` when `type != PGT_writable_page`): cannot run concurrently on `PGT_shared_page` under Qubes config because `# CONFIG_MEM_SHARING is not set`, and PV pages require `get_page_type(PGT_writable_page)` in `get_page_from_l1e`.
- `put_old_guest_table` (`:3179-3216`): checked concurrent vCPU `cmpxchg` contention at `_put_page_type` (`:2838`) when `v->arch.old_guest_table_partial == true` combined with `hypercall_preempt_check()` (`:2890`) returning `-EINTR`. Line `:3194` clears `v->arch.old_guest_table_partial = false`, causing the resumed `_put_page_type` call to drop another vCPU's validated type reference (active PT UAF) or hit `BUG_ON` (`:2815`).
- `do_mmuext_op` (`:3598-3635`, `:3652-3678`): checked concurrent pin/pin, pin/unpin, and foreign-pin vs `pg_owner->is_dying` teardown (`pg_owner->page_alloc_lock` + `test_and_clear_bit(_PGT_pinned)`).
- `do_mmu_update` (`:4043-4059`, `:4131-4216`, `:4291-4357`): checked `rcu_lock_domain_by_id`/`rcu_unlock_domain` for `pt_owner`, `get_pg_owner`/`put_pg_owner` for `pg_owner`, `page_lock`/`page_unlock` pairing (no `_put_page_type` under `page_lock`; `mod_l2/l3/l4_entry` defer via `PTF_defer`), mapcache `va` unmapping before exit without dereferencing after `put_page`, and XPTI `flush_root_pt_local`/`flush_root_pt_others` accounting (`:4174-4195`, `:4319-4351`; `toggle_guest_mode` unconditionally sets `root_pgt_changed = true` in `pv/domain.c:538`).
- Leads produced: `X43-0040-02`, `X43-0040-05`.

## e. Reference counts (general refs, type refs, domain refs)
- `_get_page_type` (`:3092-3096`, `:3144-3145`): checked `PGT_partial` extra general ref release (`if ( (x & PGT_partial) && !(nx & PGT_partial) ) put_page(page)`). On IOMMU map/unmap failure (`:3092-3096`), `_put_page_type(page, 0, NULL)` fails the `PGT_validated` `BUG_ON` (`:2815`) for non-dying domains.
- `put_page_type`, `get_page_type`, `put_page_type_preemptible`, `get_page_type_preemptible` (`:3150-3177`): checked all callers across `xen/` for balanced get/put and non-preemptible type restrictions.
- `put_old_guest_table` (`:3186-3208`): drops general ref once on completion (`:3206`); on `-EINTR` with `old_guest_table_partial == true`, corrupts `old_guest_table_partial` so the next call drops an unowned validated type ref (see `X43-0040-02`).
- `vcpu_destroy_pagetables` (`:3245-3290`): verified general/type ref balance across `guest_table`, `guest_table_user`, and preemption handoff to `old_guest_table`.
- `new_guest_cr3` (`:3335-3405`): verified ref balance for same-MFN fast path, failed `get_page_and_type_from_mfn` (including `old_guest_table` retention), and `old_base_mfn` teardown.
- `do_mmuext_op` (`:3576-3682`, `:3711-3755`, `:3864-3936`): verified general/type ref balance on every error and preemption path of `PIN`, `UNPIN`, `NEW_USER_BASEPTR`, `CLEAR_PAGE`, and `COPY_PAGE`.
- `do_mmu_update` (`:4043-4059`, `:4112-4216`, `:4245-4257`, `:4291`, `:4355-4356`): verified domain RCU locks and page/type refs on every path including `p2mt != p2m_ram_rw`, `page_lock` failure, and `goto out`.
- Leads produced: `X43-0040-01`, `X43-0040-02`.

## f. Error paths leaving state half-updated
- `_get_page_type` (`:3074-3098`): on `iommu_legacy_unmap`/`iommu_legacy_map` failure (`:3092-3096`), besides hitting `BUG_ON` at `:2815` when `!d->is_dying`, `_put_page_type` drops `PGT_count` to `0` while leaving `PGT_type_mask` set to the new `type` rather than restoring the prior type (`x & PGT_type_mask`), desynchronizing `type_info` from the IOMMU mapping state even when `d->is_dying`.
- `put_old_guest_table` (`:3192-3196`): error/preemption path on `-EINTR` clears `old_guest_table_partial` from `true` to `false`.
- `vcpu_destroy_pagetables` (`:3250-3282`), `new_guest_cr3` (`:3350-3404`), `do_mmuext_op` (`:3583-3678`, `:3713-3754`), `do_mmu_update` (`:4114-4216`, `:4271-4289`): checked all partial-progress and failure paths; `guest_table`/`guest_table_user` and `old_guest_table` handoffs remain consistent.
- Leads produced: `X43-0040-01`, `X43-0040-02`.

## g. Hypercall continuations and preemption
- `_get_page_type` (`:2984`, `:3009`): checks `preemptible && hypercall_preempt_check()` inside spin and `cmpxchg` retry loops; non-preemptible callers (`get_page_type`) only request writable/segdesc/shared types.
- `put_old_guest_table` (`:3192-3196`): `-EINTR` mishandling on continuation retry (see `X43-0040-02`).
- `vcpumask_to_pcpumask` (`:3420-3450`): loops at most `ceil(d->max_vcpus / 64)` iterations (bounded).
- `do_mmuext_op` (`:3465-3491`, `:3516-3520`, `:3955-3973`): checks `curr->arch.old_guest_table || (i && hypercall_preempt_check())` on every iteration; continuation args `(uops, (count - i) | MMU_UPDATE_PREEMPTED, pdone, foreigndom)` and `(null, MMU_UPDATE_PREEMPTED, null, rc)` preserve progress cleanly. Passing forged `uops = NULL, count = MMU_UPDATE_PREEMPTED` only echoes `(int)foreigndom` without setting `hcall_preempted`.
- `do_mmu_update` (`:4007-4035`, `:4063-4067`, `:4271-4289`): same per-iteration preemption and continuation logic; verified `i` and `ureqs` advance only after `rc == 0`.
- Leads produced: `X43-0040-02`.

## h. `ASSERT()`-only checks and guest-reachable `BUG()` / `BUG_ON()` / `domain_crash()` / `panic()`
- Build check: `# CONFIG_DEBUG is not set` in `trees/r43/xen/.config`, so all `ASSERT()` calls are compiled out.
- `_get_page_type` (`:2902-2903`, `:2927`, `:2969`, `:3050`, `:3094`): `:3050` `BUG_ON(in_irq())` is unreachable from hypercalls; `:3094` calls `_put_page_type(page, 0, NULL)` which reaches `BUG_ON` at `:2815` on IOMMU error for non-dying PV domains (`X43-0040-01`). Also checked `:3051` `d->dirty_cpumask` without null check on `d` (unlike `:3035` and `:3080`): all `_get_page_type` callers pass domain-owned pages (`d != NULL`).
- `put_page_type` (`:3153`), `get_page_type` (`:3163`), `get_page_type_preemptible` (`:3174`), `put_old_guest_table` (`:3204`), `vcpu_destroy_pagetables` (`:3288`): checked every `ASSERT()` — all callers uphold the invariants except `put_old_guest_table:3194` which lets a retry reach `BUG_ON` at `:2815` (`X43-0040-02`).
- `new_guest_cr3` (`:3401`), `do_mmuext_op` (`:3675`, `:3751`, `:3963`), `do_mmu_update` (`:4279`, `:4341`, `:4350`): checked `BUG_ON(rc)` paths (only reachable if `_put_page_type` returned an unexpected error such as `-EILSEQ` on already-corrupted lock state).
- Leads produced: `X43-0040-01`, `X43-0040-02`.

## i. Uninitialised data copied to a guest
- `do_mmuext_op` (`:3983`): copies initialized `unsigned int done` (`= 0` at `:3461`, or overwritten from guest `*pdone` at `:3490`, plus `i`) to `pdone`.
- `do_mmu_update` (`:4362`): copies initialized `unsigned int done` (`= 0` at `:3999`, or overwritten from guest `*pdone` at `:4032`, plus `i`) to `pdone`.
- No other `copy_to_guest` calls exist in lines `2894-4366`.
- Leads produced: none.

## j. 32-bit compat translation; PV/HVM/PVH differences; other vCPU state
- `CONFIG_PV32` is unset in `r43`, so `is_pv_32bit_domain()` / `is_pv_32bit_vcpu()` fold to `false` (`:3235`, `:3304`, `:3417`, `:3564`) and `PGT_pae_xen_l2` is `0`.
- `CONFIG_COMPAT=y` is enabled in `r43`, wiring `compat_mmuext_op` (`x86_64/compat/mm.c:180-326`) into the `hvm32` hypercall table (`hypercall-defs.c:262`). Checked `compat_mmuext_op` -> `do_mmuext_op`: HVM32 callers pass `nat_ops = COMPAT_ARG_XLAT_VIRT_BASE` (non-NULL) unless `count == MMU_UPDATE_PREEMPTED && cmp_uops == NULL` (which returns directly at `compat/mm.c:194`, avoiding `BUG_ON(err > 0)` at `compat/mm.c:314`), and HVM callers fail `is_pv_domain(pg_owner)` (`:3501`) on self or `xsm_mmuext_op` (`:3507`) on foreign PV domains.
- `do_mmu_update` (`hypercall-defs.c:231`) is PV-only (unreachable from HVM/PVH; reachable from PV64 stubdomains).
- Checked `write_cr` (`pv/emul-priv-op.c:825`) calling `new_guest_cr3`: on `-EINVAL` after partial L4 validation, `curr->arch.old_guest_table` stays set until the next `new_guest_cr3`/`do_mmuext_op`/`do_mmu_update`/`vcpu_destroy_pagetables`, all of which call `put_old_guest_table` first.
- Leads produced: none.

## k. XSM checks (stub domain / driver domain privilege boundaries)
- `# CONFIG_XSM is not set` in `r43`, so `xen/include/xsm/dummy.h` enforces all XSM hooks.
- `do_mmuext_op` (`:3507`, `:3597`): `xsm_mmuext_op(XSM_TARGET, currd, pg_owner)` enforces `xsm_default_action(XSM_TARGET, currd, pg_owner)` unconditionally (even for `dom_io` and `dom_xen`), and `:3501` rejects non-PV `pg_owner` (so a PV64 stubdom cannot target its HVM guest here). `MMUEXT_FLUSH_CACHE*` (`:3818`) checks `cache_flush_permitted(currd)`.
- `do_mmu_update` (`:4103`, `:4239`): `xsm_mmu_update` (`xen/include/xsm/dummy.h:651-662`) skips `xsm_default_action(action, d, f)` whenever `f == dom_io`. While `MMU_NORMAL_PT_UPDATE` re-checks `iomem_access_permitted()` in `get_page_from_l1e()` (`:886-900`), `MMU_MACHPHYS_UPDATE` (`:4220-4258`) performs no `pg_owner == dom_io` rejection and no `iomem_access_permitted()` check, allowing any unprivileged PV64 stubdomain to call `set_gpfn_from_mfn()` on every `dom_io`-owned MFN.
- Leads produced: `X43-0040-04`.

## l. Chunk XSA history (regression / incomplete-fix audit)
- `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`, so historical XSA commits touching `mm.c` were pulled from `/srv/qubes-lab/repos/xen` (`git log --grep=XSA -- xen/arch/x86/mm.c`):
  - **XSA-291** (`fad0de9862`) & **XSA-299** (`c40b33d72630`, `4e70f4476c`, `ececa12b2c`, `3c15a2d8cc`, `18b0ab6978`, `0121588ec0`): re-checking both XSA-291 and XSA-299 fix sites in this chunk uncovered two defects: (1) XSA-299's `BUG_ON` in `_put_page_type` broke XSA-291's IOMMU error recovery at `_get_page_type:3094` (`X43-0040-01`, fixed upstream only in post-4.22 commit `f78ced6adbae`); (2) XSA-299's `old_guest_table_partial` state update in `put_old_guest_table:3194` is incomplete on `-EINTR` (`X43-0040-02`, still unfixed upstream).
  - **XSA-402** (`c1c9cae3a9`): re-checking `_PGT_non_coherent` handling at `_get_page_type:3106-3123` against `get_page_from_l1e:1029-1031` showed that non-atomic `|= PGT_validated` at `:3123` can drop `_PGT_non_coherent` set for foreign WC mappings of HVM/PVH pages (`X43-0040-05`, still unfixed upstream).
  - **XSA-286 / XSA-318 / XSA-334 / XSA-343 / XSA-373 / XSA-386 / XSA-494 / XSA-516**: checked `_get_page_type` ABAC `cmpxchg` (`8cc5036bc3`), TLB flush condition (`a9949efb28`), XPTI root-PT flush in `do_mmu_update` (`055e1c3a3d`, `16a20963b3`), and `new_guest_cr3` shadow deferral (`fb0ff49fe9`); all are intact in `r43` within this chunk (XSA-494 and XSA-516 lie outside `2894-4366`).
- Leads produced: `X43-0040-01`, `X43-0040-02`, `X43-0040-05`.
