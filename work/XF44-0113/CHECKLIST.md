# Bug-Class Checklist — X44-0113 (`xen/arch/x86/mm.c:2893-4363`, tree `r44`)

Scope: 11 functions in `xen/arch/x86/mm.c:2893-4363` (`_get_page_type`, `put_page_type`, `get_page_type`, `put_page_type_preemptible`, `get_page_type_preemptible`, `put_old_guest_table`, `vcpu_destroy_pagetables`, `new_guest_cr3`, `vcpumask_to_pcpumask`, `do_mmuext_op`, `do_mmu_update`).

## a. Sizes, counts, and indices from a guest
- Checked `_get_page_type` (`mm.c:2907-2915`): `nx = x + 1` checks `(nx & PGT_count_mask) == 0` (55-bit count mask on x86_64) and returns `-EINVAL` before overflow.
- Checked `vcpumask_to_pcpumask` (`mm.c:3419-3446`): `offs` increments by 1, `vcpu_bias = offs * 64` (native) terminates at `vcpu_bias >= d->max_vcpus` (`max_vcpus <= MAX_VIRT_CPUS`), preventing multiplication overflow; `vcpu_id` from `for_each_set_bit` is `0..63` and checked against `d->max_vcpus` (`mm.c:3439`).
- Checked `do_mmuext_op` (`mm.c:3473-3493, 3567, 3833-3847, 3977-3981`): `count` masks off `MMU_UPDATE_PREEMPTED` (bit 31, max `0x7fffffff`); `guest_handle_okay(uops, count)` validates `count * sizeof(mmuext_op_t)` without 64-bit overflow; `op.cmd - MMUEXT_PIN_L1_TABLE` compared unsigned against `CONFIG_PAGING_LEVELS - 1`; `MMUEXT_SET_LDT` checks `ents <= 8192`, page alignment, and `__addr_ok(ptr)`; `foreigndom` implicitly narrows to `domid_t` (`uint16_t`) in `get_pg_owner()`; `done += i` affects only the caller's `*pdone`.
- Checked `do_mmu_update` (`mm.c:4015-4056, 4072, 4107-4136, 4230-4251`): `count` masks off `MMU_UPDATE_PREEMPTED` and passes `guest_handle_okay(ureqs, count)`; `pt_dom = foreigndom >> 16` (`1..0xffff`) passes `pt_dom - 1` (`0..0xfffe`) to `rcu_lock_domain_by_id`; `cmd = req.ptr & 7` aligns `req.ptr -= cmd` to 8 bytes so `va` offset `(req.ptr & ~PAGE_MASK)` is always 8-byte aligned within the 4 KiB mapped page; `MMU_MACHPHYS_UPDATE` shifts `req.ptr` via `maddr_to_mfn` and validates `mfn` through `get_page_from_mfn`.
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `vcpumask_to_pcpumask` (`mm.c:3434-3446`): `vcpu_id` is extracted from guest-supplied bitmap `vmask` (`copy_from_guest_offset` at `mm.c:3426`), checked with a plain branch `if ( (vcpu_id >= d->max_vcpus) ) return 0;` (`mm.c:3439`), and immediately used as `d->vcpu[vcpu_id]` (`mm.c:3441`) without `domain_vcpu()` / `array_index_nospec()`, followed by `read_atomic(&v->dirty_cpu)` and `__cpumask_set_cpu(cpu, pmask)`. Xen's own `domain_vcpu()` (`xen/include/xen/sched.h:1091-1097`) uses `array_index_nospec(vcpu_id, d->max_vcpus)` for this exact index.
- Checked all other array/pointer indices in the chunk: `pt_owner->vcpu[0]` (`mm.c:4045`, constant 0), `this_cpu(scratch_cpumask)` / `per_cpu(scratch_cpumask, cpu)` (`mm.c:3047, 3773, 3818, 4328`, current pCPU), `per_cpu(cpu_sibling_mask, cpu)` (`mm.c:3823`, iterated via `for_each_online_cpu`), and MFN-to-page conversions routed through `get_page_from_mfn` / `get_page_from_gfn`.
- Leads produced: `X44-0113-03`.

## c. Double fetch and guest memory copy handles
- Checked `vcpumask_to_pcpumask` (`mm.c:3425-3432`): uses checked `copy_from_guest_offset` into local `vmask` and iterates only over the local copy.
- Checked `do_mmuext_op` (`mm.c:3486-3493, 3519, 3977-3981`): `guest_handle_okay(uops, count)` validates the whole range before `__copy_from_guest(&op, uops, 1)` copies one entry per loop iteration into stack local `op`; checked `copy_from_guest`/`copy_to_guest` are used for `pdone`; if guest memory at `uops[i]` changes across a preemption continuation (`-ERESTART`), the prior partial state (`old_guest_table`, `guest_table_user`, `PGT_partial`) remains self-consistent before re-reading `uops[i]`.
- Checked `do_mmu_update` (`mm.c:4028-4035, 4066, 4356-4360`): `guest_handle_okay(ureqs, count)` validates the range before `__copy_from_guest(&req, ureqs, 1)` copies into local `req`; checked `copy_from_guest`/`copy_to_guest` are used for `pdone`.
- Leads produced: none.

## d. Locking, RCU, concurrency, and use-after-free
- Checked `_get_page_type` (`mm.c:2904-3146`): atomic `cmpxchg(&page->u.inuse.type_info, x, nx)` establishes an exclusive validation lock (`!(nx & PGT_validated)`); non-atomic updates to `PGT_non_coherent` (`mm.c:3112`) and `PGT_validated` (`mm.c:3122`) execute only while holding that lock; `get_page_from_l1e` (`mm.c:1027`) only sets `PGT_non_coherent` after `get_page_type(PGT_writable_page)` returns with `PGT_validated` set.
- Checked `put_old_guest_table` (`mm.c:3178-3215`): runs lock-free against concurrent vCPUs calling `_get_page_type()` on `v->arch.old_guest_table`. When `v->arch.old_guest_table_partial == true`, a concurrent `_get_page_type()` winning `cmpxchg` causes `_put_page_type()` (`mm.c:2837-2890`) to fail `cmpxchg` and return `-EINTR` when `hypercall_preempt_check()` is true; `put_old_guest_table()` (`mm.c:3193`) then clears `v->arch.old_guest_table_partial` to `false`. On the next continuation, `put_old_guest_table()` calls `_put_page_type()` without `PTF_partial_set`, dropping another vCPU's validated type reference (active page-table UAF / writable live PT) or triggering `BUG_ON` at `mm.c:2814-2815`. Also checked interaction with `_put_final_page_type` (`mm.c:2767-2773`) / `demote_l{2,3,4}_table` (`mm.c:1904, 1952, 1983`).
- Checked `do_mmuext_op` (`mm.c:3495-3509, 3615-3619, 3972`): `pg_owner` RCU lock is released on all exits; `nrspin_lock(&pg_owner->page_alloc_lock)` is paired cleanly in `MMUEXT_PIN_*`.
- Checked `do_mmu_update` (`mm.c:4040-4056, 4137-4201, 4288, 4352-4353`): `pt_owner` and `pg_owner` RCU locks are released on all exit paths (including early `goto out` and `pt_owner == d`); `page_lock(page)` is always paired with `page_unlock(page)` with no early exits inside the locked section.
- Leads produced: `X44-0113-02`.

## e. Reference counts and error-path leaks/underflows
- Checked `_get_page_type` (`mm.c:3073-3097, 3143-3145`): on `iommu_legacy_map`/`iommu_legacy_unmap` failure (`rc != 0`), `_get_page_type` calls `_put_page_type(page, 0, NULL)` while `PGT_validated` is clear (`mm.c:2929`), violating `_put_page_type`'s `BUG_ON` precondition (`mm.c:2814-2815`) whenever `!d->is_dying`, and leaving `type_info` overwritten with the new type instead of the prior type if `d->is_dying`. Verified `PGT_partial` general-ref release at `mm.c:3143-3144` cannot coincide with the IOMMU branch because `x & PGT_partial` implies non-zero count and equal type.
- Checked `put_old_guest_table` (`mm.c:3185-3214`): erroneous clearing of `old_guest_table_partial` on `-EINTR` causes a type reference count underflow on continuation when another vCPU concurrently validated the page.
- Checked `put_page_type`, `get_page_type`, `put_page_type_preemptible`, `get_page_type_preemptible`, `vcpu_destroy_pagetables`, `new_guest_cr3`, `do_mmuext_op`, and `do_mmu_update`: verified general and type refcounts across `MMUEXT_PIN_*` (`pin_drop`, `-ERESTART`, `-EINVAL` with/without `old_guest_table`), `MMUEXT_UNPIN_TABLE`, `MMUEXT_NEW_USER_BASEPTR`, `MMUEXT_CLEAR_PAGE`, `MMUEXT_COPY_PAGE`, `MMU_NORMAL_PT_UPDATE` (`page_lock` vs `get_page_type(PGT_writable_page)`), and `MMU_MACHPHYS_UPDATE`.
- Leads produced: `X44-0113-01`, `X44-0113-02`.

## f. Error paths leaving state half-updated
- Checked `_get_page_type` (`mm.c:3073-3097`): `page->u.inuse.type_info` was already updated from the old type to the new `type` at `mm.c:2929-2930, 3005`; on `iommu_legacy_unmap`/`iommu_legacy_map` error, calling `_put_page_type(page, 0, NULL)` hits `BUG_ON` (`!d->is_dying`) or drops count to 0 while leaving the new type in `type_info` (`d->is_dying`), losing the `PGT_writable_page` state required by `cleanup_page_mappings()` (`mm.c:2480`).
- Checked `put_old_guest_table` (`mm.c:3191-3195`): on `-EINTR`, `v->arch.old_guest_table_partial` is unconditionally overwritten with `false`, losing the distinction between a partial cleanup handle and an owned full type reference.
- Checked `vcpu_destroy_pagetables` (`mm.c:3244-3289`), `new_guest_cr3` (`mm.c:3334-3405`), `do_mmuext_op` (`mm.c:3580-3754`), and `do_mmu_update` (`mm.c:4107-4255`): verified state transitions on every error return.
- Leads produced: `X44-0113-01`, `X44-0113-02`.

## g. Hypercall continuations and preemption
- Checked `_get_page_type` (`mm.c:2982-2988, 3008-3009`): checks `preemptible && hypercall_preempt_check()`; non-preemptible callers only wait for active hypervisor-context validation on another pCPU.
- Checked `put_old_guest_table` (`mm.c:3185-3195`): `-EINTR` from `_put_page_type` (`mm.c:2889-2890`, triggered deterministically when `local_events_need_delivery()` makes `hypercall_preempt_check()` true) is converted to `-ERESTART` after corrupting `old_guest_table_partial` to `false`.
- Checked `do_mmuext_op` (`mm.c:3462-3488, 3511-3517, 3952-3981`) and `do_mmu_update` (`mm.c:4004-4032, 4058-4064, 4268-4286, 4356-4360`): both drain `old_guest_table` on entry, check `curr->arch.old_guest_table || (i && hypercall_preempt_check())` on every iteration, encode `(count - i) | MMU_UPDATE_PREEMPTED`, preserve progress in `*pdone`, and use the `(null, MMU_UPDATE_PREEMPTED, null, rc)` continuation to drain `old_guest_table` after an error or final iteration.
- Leads produced: `X44-0113-02`.

## h. `ASSERT`-only checks and guest-reachable `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()`
- Checked all 17 `ASSERT`/`BUG_ON` sites in `mm.c:2893-4363`:
  - `mm.c:2901, 2902, 2926, 2968, 3049` (`_get_page_type`): invariants enforced by callers and `!CONFIG_PV32`.
  - `mm.c:3093` (`_get_page_type`): reaches `BUG_ON` in `_put_page_type` (`mm.c:2814-2815`) on IOMMU map/unmap error for non-dying PV domains.
  - `mm.c:3152, 3162, 3173, 3203, 3287`: wrappers and cleanup asserts; callers pass only non-preemptible types to `get_page_type`/`put_page_type` and drain `old_guest_table` before `get_page_type_preemptible`.
  - `mm.c:3193` (`put_old_guest_table`): corrupted `old_guest_table_partial = false` reaches `BUG_ON` in `_put_page_type` (`mm.c:2814-2815`) if the page still has `PGT_partial` or `!PGT_validated` on continuation, or `BUG_ON(rc)` at `mm.c:3400, 3672, 3748` if underflow leaves a locked page at count 1 (`-EILSEQ`).
  - `mm.c:3400, 3672, 3748, 3960, 4276, 4338, 4347`: hold unless an upstream refcount invariant is broken.
- Leads produced: `X44-0113-01`, `X44-0113-02`.

## i. Uninitialized data copied to a guest
- Checked every `copy_to_guest` in `mm.c:2893-4363`: only `copy_to_guest(pdone, &done, 1)` at `mm.c:3980` (`do_mmuext_op`) and `mm.c:4359` (`do_mmu_update`). `done` is a scalar `unsigned int` initialized to `0` at `mm.c:3458` and `mm.c:3996`, with no struct padding.
- Leads produced: none.

## j. 32-bit compat translation, PV/HVM/PVH differences, and other vCPUs
- Checked `xen/.config`: `CONFIG_PV=y`, `CONFIG_HVM=y`, `CONFIG_COMPAT=y`, `CONFIG_PV32` is not set, `CONFIG_SHADOW_PAGING` is not set, `CONFIG_PV_LINEAR_PT` is not set.
- Checked `hypercall-defs.c:232, 263`: `mmu_update` is PV64-only (`do_mmu_update`); `mmuext_op` is wired for PV64 (`do_mmuext_op`), HVM64 (`do_mmuext_op`), and HVM32 (`compat_mmuext_op` -> `do_mmuext_op`).
- Checked `compat_mmuext_op` (`xen/arch/x86/x86_64/compat/mm.c:180-326`) interacting with `do_mmuext_op`: `nat_ops` is non-NULL (`COMPAT_ARG_XLAT_VIRT_BASE`), HVM/PVH self-calls fail `!is_pv_domain(pg_owner)` at `mm.c:3498`, and HVM cross-domain calls fail `xsm_mmuext_op` unless dom0.
- Checked `do_mmu_update` multi-vCPU XPTI root page-table flush accounting (`mm.c:4171-4192, 4316-4344`): verified `page_lock_unsafe()` (`mm.c:2054`) increments `type_info` count by 1 and `guest_table_user` holds its own type ref, matching the `1 + pinned + guest_table_user + local_in_use` check.
- Checked `put_old_guest_table` multi-vCPU race (`mm.c:3185-3195`) against concurrent `_get_page_type` on another vCPU.
- Leads produced: `X44-0113-02`.

## k. XSM checks for stub domains and driver domains
- Checked `xsm_mmuext_op` (`mm.c:3504`, `dummy.h:659-663`) and `xsm_memory_pin_page` (`mm.c:3594`): require `XSM_TARGET`; combined with `is_pv_domain(pg_owner)` (`mm.c:3498`), a PV64 stubdom cannot target its HVM target domain or `dom_io`/`dom_xen` in `do_mmuext_op`.
- Checked `do_mmu_update` `MMU_NORMAL_PT_UPDATE` / `PRESERVE_AD` / `NO_TRANSLATE` (`mm.c:4081-4104`): calls `xsm_mmu_update(XSM_TARGET, d, pt_owner, pg_owner, xsm_needed)`; when `pg_owner == dom_io`, `get_page_from_l1e` (`mm.c:882-909`) enforces `iomem_access_permitted` on both `pg_owner` (reverted to `curr->domain`) and `l1e_owner`; when `pt_owner` is the stubdom's HVM target, `paging_mode_refcounts(pt_owner)` rejects it at `mm.c:4088`.
- Checked `do_mmu_update` `MMU_MACHPHYS_UPDATE` (`mm.c:4217-4255`): checks `d == pt_owner` and `!paging_mode_translate(pg_owner)`, then calls `xsm_mmu_update(XSM_TARGET, d, NULL, pg_owner, XSM_MMU_MACHPHYS_UPDATE)` (`mm.c:4236`). Under default dummy XSM (`# CONFIG_XSM is not set`, `xen/include/xsm/dummy.h:646-656`), `if ( f != dom_io )` skips `xsm_default_action` for `f == dom_io` regardless of `XSM_MMU_MACHPHYS_UPDATE`, and `t` is `NULL`, so any unprivileged PV64 stub domain passes the check and overwrites global M2P entries (`machine_to_phys_mapping[mfn]`) for any `dom_io`-owned page (`mfn 0..255` and all e820 holes `< max_page`).
- Leads produced: `X44-0113-04`.

## l. Chunk XSA history
- `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`, so the newest upstream Xen git log (`ssh aws /srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`) was inspected directly for `xen/arch/x86/mm.c`.
- Reviewed fixes touching this chunk: XSA-291 (`fad0de9862`), XSA-299 (`c40b33d726`, `3c15a2d8cc`, `18b0ab6978`, `4e70f4476c`, `ececa12b2c`), `8cc5036bc3` (ABAC `cmpxchg` race in `_get_page_type`), `a9949efb28` (TLB flush in `_get_page_type`), `c1c9cae3a9` (`PGT_non_coherent`), and post-4.22.0 `f78ced6adbae` (`_get_page_type` IOMMU failure path).
- Re-checking XSA-291 and XSA-299 fix sites directly identified `X44-0113-01` (broken XSA-291 error path introduced by XSA-299 `c40b33d726`, fixed post-4.22.0 by `f78ced6adbae` which is absent from `r43` and `r44`) and `X44-0113-02` (incomplete XSA-299 fix in `put_old_guest_table` from `c40b33d726`, still unfixed in `r43`, `r44`, and upstream staging `119f9b8f47`).
- Leads produced: `X44-0113-01`, `X44-0113-02`.
