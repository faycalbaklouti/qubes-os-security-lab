# Findings — Chunk `X43-0040` (`xen/arch/x86/mm.c:2894-4366`, tree `r43`)

## LEAD X43-0040-01 | xen/arch/x86/mm.c:3094 | _get_page_type() calls _put_page_type(page, 0, NULL) on an unvalidated page after IOMMU map/unmap failure

- **Path from attacker to line:**
  1. PV64 domain with IOMMU page-table sync enabled (`is_pv_domain(d) && need_iommu_pt_sync(d)`) issues a hypercall triggering a page type transition between `PGT_writable_page` and another type (e.g., `HYPERVISOR_mmuext_op` -> `do_mmuext_op()` at `xen/arch/x86/mm.c:3583` -> `get_page_type_preemptible()` at `:3176`, or `HYPERVISOR_mmu_update` -> `do_mmu_update()` at `:4145` -> `mod_l1_entry()` -> `get_page_from_l1e()` at `:1008` -> `get_page_type()` at `:3159`).
  2. `_get_page_type()` (`xen/arch/x86/mm.c:2896-3148`) acquires the type transition from count 0 (`:2918-2932`), clearing `PGT_validated` (`nx &= ~(PGT_type_mask | PGT_validated); nx |= type;`) and committing `nx` via `cmpxchg` (`:3006`).
  3. At `:3074-3096`, `((x & PGT_type_mask) == PGT_writable_page) != (type == PGT_writable_page)` is true and `need_iommu_pt_sync(d) && is_pv_domain(d)` holds, so Xen calls `iommu_legacy_unmap()` (`:3085`) or `iommu_legacy_map()` (`:3088`).
  4. If the IOMMU call fails (e.g., `-ENOMEM` from `iommu_alloc_pgtable()` in `intel_iommu_map_page()` / `intel_iommu_unmap_page()` superpage shatter at `xen/drivers/passthrough/vtd/iommu.c:2135,2243` or `amd/iommu_map.c:333`, or an `iommu_iotlb_flush()` error), `:3094` calls `_put_page_type(page, 0, NULL)`.
  5. `_put_page_type()` (`xen/arch/x86/mm.c:2814-2816`) checks `if ( !(flags & PTF_partial_set) ) BUG_ON((x & PGT_partial) || !((x & PGT_validated) || page_get_owner(page)->is_dying));`.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/mm.c:3074-3098
    if ( unlikely(((x & PGT_type_mask) == PGT_writable_page) !=
                  (type == PGT_writable_page)) )
    {
        /* Special pages should not be accessible from devices. */
        struct domain *d = page_get_owner(page);

        if ( d && unlikely(need_iommu_pt_sync(d)) && is_pv_domain(d) )
        {
            mfn_t mfn = page_to_mfn(page);

            if ( (x & PGT_type_mask) == PGT_writable_page )
                rc = iommu_legacy_unmap(d, _dfn(mfn_x(mfn)),
                                        1UL << PAGE_ORDER_4K);
            else
                rc = iommu_legacy_map(d, _dfn(mfn_x(mfn)), mfn,
                                      1UL << PAGE_ORDER_4K,
                                      IOMMUF_readable | IOMMUF_writable);

            if ( unlikely(rc) )
            {
                _put_page_type(page, 0, NULL);
                goto out;
            }
        }
    }
  ```
  - `shown` (host crash via `BUG_ON`): Entering `:3074` requires `(x & PGT_type_mask) != type`, which is only possible when `(x & PGT_count_mask) == 0` (`:2918-2932`), where `:2930` unconditionally cleared `PGT_validated`. When `iommu_legacy_unmap`/`iommu_legacy_map` fails, `iommu_map()`/`iommu_unmap()` (`xen/drivers/passthrough/iommu.c:370,442`) calls `domain_crash(d)` for non-hwdom (which sets `d->is_shutting_down = 1`, NOT `d->is_dying`, per `xen/common/domain.c:1076,1104`) and does not crash `dom0`. Therefore `flags == 0`, `PGT_validated == 0`, and `page_get_owner(page)->is_dying == 0`, so `_put_page_type(page, 0, NULL)` unconditionally hits `BUG_ON` at `xen/arch/x86/mm.c:2815` and panics the host.
  - `shown` (IOMMU / `type_info` state desynchronization): Even if `d->is_dying` is non-zero (or after upstream's `PTF_recovery` fix `f78ced6adbae`), `_put_page_type()` decrements `type_info` from `(type | 1)` to `(type | 0)` without restoring the prior `x & PGT_type_mask`. If `iommu_legacy_unmap()` failed when transitioning from `PGT_writable_page` to e.g. `PGT_l1_page_table`, `type_info` records `PGT_l1_page_table | 0` while the frame remains mapped in the IOMMU; subsequent `cleanup_page_mappings()` (`mm.c:2483`) checks `(type_info & PGT_type_mask) == PGT_writable_page` and skips unmapping it, and for `dom0` (not crashed on IOMMU error) a retry of `_get_page_type(page, PGT_l1_page_table)` skips `:3074` because `(x & PGT_type_mask) == type`.

- **Preconditions under Qubes defaults:**
  - Domain must be a PV domain with `need_iommu_pt_sync(d) == true` (`is_iommu_enabled(d) && !iommu_use_hap_pt(d)`, set in `xen/drivers/passthrough/iommu.c:234-235`), AND `iommu_legacy_map()` or `iommu_legacy_unmap()` must return an error (e.g., Xen heap exhaustion causing `iommu_alloc_pgtable()` to return NULL during page-table allocation or superpage shattering, or an IOTLB flush failure).
  - Under Qubes OS defaults, driver domains with PCI passthrough (`sys-net`, `sys-usb`) run in `hvm` mode (`qubes-core-admin/qubes/vm/qubesvm.py:262-263`), PV64 stub domains have no PCI devices / IOMMU enabled, and PV64 `dom0` is trusted (and relaxed unless `iommu=dom0-strict` is set). Only a non-default PV qube with PCI passthrough (`virt_mode=pv`) or `dom0` with `iommu=dom0-strict` satisfies `is_pv_domain(d) && need_iommu_pt_sync(d)`.
  - Could not establish whether an untrusted PV guest with PCI passthrough can reliably exhaust Xen's global page allocator (`iommu_alloc_pgtable`) on demand without hitting its own `max_pages` limit first.

- **Decisive observation for a lab test:**
  - In a PV64 domain with `need_iommu_pt_sync(d)` active, inject or provoke a non-zero return from `iommu_legacy_map()` or `iommu_legacy_unmap()` during a type transition in `_get_page_type()` while `d->is_dying == 0`; observe an immediate Xen `BUG at arch/x86/mm.c:2815` host panic.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **fixed post-4.22.0** by commit `f78ced6adbaef158b62a5d7a368f95368b36cc62` (2026-10-29, `"x86/mm: special-case IOMMU (un)mapping failure path in _get_page_type()"`), which introduces `PTF_recovery` (`Fixes: c40b33d72630`, XSA-299). Neither `r43` (4.19.6-9) nor `r44` (4.22.0-1) carries `f78ced6adbae`. Note that `f78ced6adbae` resolves the `BUG_ON` crash but still leaves the new `type` in `type_info` rather than restoring `x & PGT_type_mask`.
  - `xsa-history.tsv`: `-` for `xen/arch/x86/mm.c` (upstream commit has no XSA number; regression from XSA-299).
  - Tracker `/srv/qubes-lab/tracker`: already noted in `work/XF44-0113/FINDINGS.md` (`X44-0113-01`), `work/EXP-U68/covered-clean.md:89`, and `work/EXP-U26/notes/02-pv-mmu-physdev.md:52`.

- **Comparison with `r44`:**
  - Identical vulnerable code in `r44` (`xen/arch/x86/mm.c:3093`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:_get_page_type` top hits checked: `_put_page_type` (`:2787`), `validate_page` (`:2609`), `_put_final_page_type` (`:2747`), `get_page_type` (`:3157`), `get_page_and_type_from_mfn` (`:1059`), `put_page_type` (`:3150`), `devalidate_page` (`:2689`).
  - `xenidx.py query --tree r43 "put page type on error path before page is validated"` top hits checked: `put_page_type` (`:3150`), `validate_page` (`:2609`), `_put_page_type` (`:2787`), `_put_final_page_type` (`:2747`), `put_pt_page` (`:1247`), `devalidate_page` (`:2689`).
  - Result: `validate_page()` (`:2658,2669`) updates `page->u.inuse.type_info` directly instead of calling `_put_page_type()`; no other caller calls `_put_page_type(page, 0, NULL)` on an unvalidated page.

- **Optional features / parameters:**
  - PV domain with PCI passthrough (`virt_mode=pv` + assigned PCI device): Qubes default is `virt_mode="hvm"` for any VM with PCI devices (`qubes-core-admin/qubes/vm/qubesvm.py:262-263`), and `virt_mode="pvh"` otherwise (`:268`). Guest cannot change `virt_mode` or assign PCI devices.
  - `iommu=dom0-strict` (`iommu_hwdom_strict`): default is `false` (`xen/drivers/passthrough/iommu.c:55`, overridden only by Xen command line or `check_hwdom_reqs`); `trees/r43/xen/.config` sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`. Guest cannot change it.

- **Ratings:**
  - `defect: high` — Unconditional host `BUG_ON` crash on IOMMU error path in `_get_page_type()` (confirmed by upstream fix `f78ced6adbae`) plus residual `type_info`/IOMMU state mismatch.
  - `trigger under Qubes defaults: low` — Default Qubes PV64 stubdomains have no IOMMU/PCI passthrough, default driver domains are HVM (not PV), and triggering IOMMU allocation/flush failure requires non-default PV PCI passthrough plus memory/hardware failure.

---

## LEAD X43-0040-02 | xen/arch/x86/mm.c:3194 | put_old_guest_table() clears old_guest_table_partial on -EINTR, enabling type-refcount underflow or host BUG_ON

- **Path from attacker to line:**
  1. A multi-vCPU PV64 guest (`max_vcpus >= 2`) leaves a partially devalidated or partially validated L2/L3/L4 page table `P` in `vcpu0->arch.old_guest_table = P` with `vcpu0->arch.old_guest_table_partial = true` and `P->u.inuse.type_info == (PGT_lN_page_table | PGT_partial | 1)` (for example, via preemption during `MMUEXT_UNPIN_TABLE` at `xen/arch/x86/mm.c:3661-3671`, `MMUEXT_NEW_BASEPTR` -> `new_guest_cr3()` at `:3391-3397`, `MMUEXT_NEW_USER_BASEPTR` at `:3737-3747`, or partial validation failure in `promote_l2/l3/l4_table`).
  2. `vcpu0` resumes the hypercall continuation (or invokes `HYPERVISOR_mmuext_op` / `HYPERVISOR_mmu_update` / `new_guest_cr3`), entering `put_old_guest_table(vcpu0)` (`xen/arch/x86/mm.c:3179-3216`, called from `:3465`, `:4007`, `:3335`).
  3. `put_old_guest_table(vcpu0)` calls `_put_page_type(P, PTF_preemptible | PTF_partial_set, v->arch.old_guest_ptpg)` (`:3186-3190`).
  4. Inside `_put_page_type()` (`:2787-2893`), `vcpu0` reads `y = P->u.inuse.type_info` (`PGT_lN | PGT_partial | 1`) at `:2790`, passes the `PTF_partial_set` check (`:2817`), and attempts `cmpxchg(&P->u.inuse.type_info, x, x & ~(PGT_validated | PGT_partial))` at `:2838`.
  5. Concurrently, `vcpu1` calls `HYPERVISOR_mmuext_op` (e.g., `MMUEXT_PIN_L2_TABLE` / `MMUEXT_NEW_BASEPTR`) on the same page `P`, entering `_get_page_type(P, PGT_lN, true)` and winning `cmpxchg` at `:3006` first (clearing `PGT_partial` to take over validation).
  6. `vcpu0`'s `cmpxchg` at `:2838` fails (`y != x`) and breaks out of `switch` to `:2890`, where `preemptible && hypercall_preempt_check()` (`xen/include/xen/sched.h:909-912`, true whenever `local_events_need_delivery()` is set, e.g. by an unmasked pending event channel on `vcpu0`) returns `-EINTR` (`:2891`).
  7. Back in `put_old_guest_table(vcpu0)`, `:3192-3196` executes `v->arch.old_guest_table_partial = (rc == -ERESTART);`, setting `old_guest_table_partial = false` and returning `-ERESTART`.
  8. On the next continuation entry into `put_old_guest_table(vcpu0)`, `:3186-3190` invokes `_put_page_type(P, PTF_preemptible, ptpg)` **without** `PTF_partial_set`.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/mm.c:3179-3196
  int put_old_guest_table(struct vcpu *v)
  {
      int rc;

      if ( !v->arch.old_guest_table )
          return 0;

      rc = _put_page_type(v->arch.old_guest_table,
                          PTF_preemptible |
                          ( v->arch.old_guest_table_partial ?
                            PTF_partial_set : 0 ),
                          v->arch.old_guest_ptpg);

      if ( rc == -ERESTART || rc == -EINTR )
      {
          v->arch.old_guest_table_partial = (rc == -ERESTART);
          return -ERESTART;
      }
  ```
  ```c
  // xen/arch/x86/mm.c:2814-2840 and :2890-2891 (_put_page_type)
          if ( !(flags & PTF_partial_set) )
              BUG_ON((x & PGT_partial) ||
                     !((x & PGT_validated) || page_get_owner(page)->is_dying));
          else if ( !(x & PGT_partial) )
              return 0;
  ...
                  if ( unlikely((y = cmpxchg(&page->u.inuse.type_info,
                                             x, nx)) != x) )
                      break;
  ...
          if ( preemptible && hypercall_preempt_check() )
              return -EINTR;
  ```
  - The attacker controls the page-table page `P`, concurrent hypercalls on `vcpu0` and `vcpu1`, and `local_events_need_delivery()` on `vcpu0` (via shared-info event-channel pending state / inter-vCPU IPI event channel).
  - XSA-299 (`c40b33d72630`) introduced `old_guest_table_partial` specifically so a vCPU cleaning up `PGT_partial` (which does NOT own a full type reference) will no-op at `:2817` if another vCPU took over `PGT_partial`. Line `:3194` erroneously assumes `-EINTR` can only occur when `old_guest_table_partial` was already `false`, forgetting that `_put_page_type()` can return `-EINTR` at `:2891` after a `cmpxchg` failure at `:2838` even when `PTF_partial_set` was set.
  - Consequences:
    - `shown` (type-reference underflow / active page-table devalidation): If `vcpu1` completes validating `P` before `vcpu0`'s continuation resumes, `P->u.inuse.type_info` is `(PGT_lN | PGT_validated | 1)` where the single type reference belongs exclusively to `vcpu1` (e.g., `vcpu1`'s active CR3, parent page table entry, or `PGT_pinned`). Because `vcpu0->arch.old_guest_table_partial` was corrupted to `false`, `vcpu0`'s resumed `_put_page_type(P, PTF_preemptible, NULL)` passes the `BUG_ON` at `:2815` and drops `vcpu1`'s type reference from 1 to 0, devalidating `P` while `P` remains active in hardware CR3 / parent page table.
    - `inferred` (guest-to-hypervisor arbitrary host physical R/W): Once `P`'s type count reaches 0 while still referenced by an active page table / CR3, the guest can retype `P` to `PGT_writable_page` and write arbitrary unvalidated PTEs into a live page table.
    - `shown` (host crash via `BUG_ON`): If `vcpu1` has not yet set `PGT_validated` (page is still validate-locked `PGT_lN | 1` or re-entered `PGT_partial`) when `vcpu0` resumes, `_put_page_type()` without `PTF_partial_set` immediately trips `BUG_ON` at `:2815` and crashes the host.

- **Preconditions under Qubes defaults:**
  - Requires a PV64 domain with at least 2 vCPUs (`max_vcpus >= 2`) to contend on `_put_page_type`'s `cmpxchg` at `:2838` against `_get_page_type` at `:3006` on the same L2/L3/L4 page.
  - Under Qubes OS defaults, all PV64 stub domains are hard-coded to `dm_config->b_info.max_vcpus = 1` in `tools/libs/light/libxl_dm.c:2329`. Ordinary AppVMs default to `pvh` and PCI driver domains (`sys-net`, `sys-usb`) default to `hvm` (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`), which cannot call PV page-table validation. Only a non-default multi-vCPU PV64 qube (`virt_mode=pv` with `vcpus >= 2`) or a modified stubdom configuration satisfies `max_vcpus >= 2`.
  - Could not establish any single-vCPU way for `_put_page_type(P, PTF_preemptible | PTF_partial_set, NULL)` to return `-EINTR` under `CONFIG_PV_LINEAR_PT=n` (a 1-vCPU guest has no concurrent writer to fail `cmpxchg` at `:2838`, and `demote_l2/l3/l4_table` only check `hypercall_preempt_check()` after decrementing `i < L*_PAGETABLE_ENTRIES - 1`).

- **Decisive observation for a lab test:**
  - In a 2-vCPU PV64 guest, arrange for `vcpu0` to hold `old_guest_table = P` with `old_guest_table_partial = true` while `vcpu1` concurrently pins/validates `P` and an unmasked event channel keeps `local_events_need_delivery()` true on `vcpu0`. Observe either (a) Xen `BUG at arch/x86/mm.c:2815` during `put_old_guest_table()` continuation, or (b) `P`'s `type_info` count dropping to `0` while `vcpu1` still has `P` pinned (`PGT_pinned` set) or installed in `vcpu1->arch.guest_table`, allowing `P` to be mapped writable.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **unfixed**. `git log -L :put_old_guest_table:xen/arch/x86/mm.c` shows `put_old_guest_table()` has not been modified since XSA-299 commit `c40b33d72630` (2019-10-10).
  - `xsa-history.tsv`: `-` for `xen/arch/x86/mm.c`.
  - Tracker `/srv/qubes-lab/tracker`: reported for `r44` in `work/XF44-0113/FINDINGS.md` (`X44-0113-02`); absent from `advisories/` and `docs/`.

- **Comparison with `r44`:**
  - Identical vulnerable code in `r44` (`xen/arch/x86/mm.c:3193`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:put_old_guest_table` top hits checked: `vcpu_destroy_pagetables` (`:3218`), `put_pt_page` (`:1247`), `_put_page_type` (`:2787`), `arch_set_info_guest` (`arch/x86/domain.c:1090`), `put_page_and_type_preemptible` (`asm/mm.h:436`), `_put_final_page_type` (`:2747`).
  - `xenidx.py query --tree r43 "clearing partial pagetable flag on EINTR preemption restart"` top hits checked: `vcpu_destroy_pagetables` (`:3218`), `put_pt_page` (`:1247`) (other hits were unrelated IRQ/VMX/EPT helpers).
  - Result: All other `old_guest_table_partial = (rc == -ERESTART)` assignments in `vcpu_destroy_pagetables` (`:3280`), `new_guest_cr3` (`:3397`), and `do_mmuext_op` (`:3671,3747`) follow `put_page_and_type_preemptible()` (which starts from a full validated type ref, never `PTF_partial_set`), so setting `false` on `-EINTR` is correct there. One closely related sibling outside this chunk was spotted in `demote_l3_table` (`:1956`) and `demote_l4_table` (`:1987`): if a partially devalidated L3/L4 has `nr_validated_ptes == 511` and `partial_flags == PTF_partial_set` and the recursive `put_page_from_l[34]e` returns `-EINTR` on slot 511, `i < L*_PAGETABLE_ENTRIES - 1` is false, returning `-EINTR` to `_put_final_page_type` (`:2768-2774`), which sets `PGT_validated` on the partially devalidated table.

- **Optional features / parameters:**
  - PV64 domain with `max_vcpus >= 2`: Qubes PV64 stub domains hard-code `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`), and default qube `virt_mode` is `pvh` (or `hvm` with PCI devices) per `qubes-core-admin/qubes/vm/qubesvm.py:261-268`. Guest cannot change `max_vcpus` or `virt_mode`.

- **Ratings:**
  - `defect: high` — Incomplete XSA-299 fix permitting active page-table type-refcount underflow (guest-to-hypervisor isolation break) or host `BUG_ON` crash in a multi-vCPU PV64 guest.
  - `trigger under Qubes defaults: low` — Default Qubes PV64 stubdomains are locked to `max_vcpus = 1` in `libxl_dm.c:2329`; exploitation requires a non-default multi-vCPU PV64 qube.

---

## LEAD X43-0040-03 | xen/arch/x86/mm.c:3444 | vcpumask_to_pcpumask() indexes d->vcpu[vcpu_id] without domain_vcpu()/array_index_nospec()

- **Path from attacker to line:**
  1. Any PV64 guest (including any default 1-vCPU Qubes PV64 stub domain) invokes either:
     - `HYPERVISOR_mmuext_op` (`hypercall-defs.c:262`) -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3453`) with `op.cmd = MMUEXT_TLB_FLUSH_MULTI` or `MMUEXT_INVLPG_MULTI` and `foreigndom = DOMID_SELF` -> `vcpumask_to_pcpumask()` at `xen/arch/x86/mm.c:3780`; or
     - `HYPERVISOR_update_va_mapping` (`hypercall-defs.c:245`) -> `__do_update_va_mapping()` (`xen/arch/x86/mm.c:4473`) with `UVMF_MULTI` (`bmap_ptr` encoded in `flags`) -> `vcpumask_to_pcpumask()` at `xen/arch/x86/mm.c:4541` or `:4561`.
  2. `vcpumask_to_pcpumask()` (`xen/arch/x86/mm.c:3411-3451`) copies a 64-bit `vmask` word from guest memory (`:3427`), extracts a bit index `vcpu_id = ffsl(vmask) - 1 + vcpu_bias` (`:3439-3441`), checks `if ( (vcpu_id >= d->max_vcpus) ) return 0;` (`:3442`), and indexes `d->vcpu[vcpu_id]` (`:3444`) without `array_index_nospec()` / `domain_vcpu()`.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/mm.c:3435-3449
        while ( vmask )
        {
            unsigned int cpu;

            vcpu_id = ffsl(vmask) - 1;
            vmask &= ~(1UL << vcpu_id);
            vcpu_id += vcpu_bias;
            if ( (vcpu_id >= d->max_vcpus) )
                return 0;
            if ( (v = d->vcpu[vcpu_id]) == NULL )
                continue;
            cpu = read_atomic(&v->dirty_cpu);
            if ( is_vcpu_dirty_cpu(cpu) )
                __cpumask_set_cpu(cpu, pmask);
        }
  ```
  - For a default 1-vCPU Qubes PV64 stub domain (`d->max_vcpus == 1`), `d->vcpu` is a 1-element pointer allocation (8 bytes). The guest controls all 64 bits of `vmask` at `offs = 0`, so `vcpu_id` can be any value in `1..63` (`8..504` bytes past the start of `d->vcpu`).
  - `shown`: Under `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` (enabled in `trees/r43/xen/.config`), Xen's standard `domain_vcpu()` helper (`xen/include/xen/sched.h:1045-1051`) wraps `array_index_nospec(vcpu_id, d->max_vcpus)` around `d->vcpu[idx]`. `vcpumask_to_pcpumask()` omits `array_index_nospec()` / `domain_vcpu()`, so branch misprediction at `:3442` speculatively loads an out-of-bounds heap pointer `v = d->vcpu[vcpu_id]` (`:3444`), dereferences `v->dirty_cpu` (`:3446`), and performs a dependent memory access into `pmask` via `__cpumask_set_cpu(cpu, pmask)` (`:3448`).
  - `inferred`: Speculative out-of-bounds read and dependent cache-line side channel (Spectre v1 gadget) leaking adjacent Xen heap pointers / values from a compromised PV64 stub domain.

- **Preconditions under Qubes defaults:**
  - Any PV64 domain (including every default 1-vCPU PV64 stub domain `sys-net-dm`, `sys-usb-dm`, or any HVM stub domain). `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` is enabled in `trees/r43/xen/.config`. No special devices, privileges, or multi-vCPU configuration required.

- **Decisive observation for a lab test:**
  - Disassemble `vcpumask_to_pcpumask` in the shipped `xen-syms` (`r43`) and confirm no `sbb`/`and` (`array_index_nospec`) or `lfence` mitigation appears between the `vcpu_id >= d->max_vcpus` comparison and the `d->vcpu[vcpu_id]` load (unlike `domain_vcpu()` callers such as `evtchn_bind_vcpu`).

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **unfixed**. Commit `78ce2be733` (2024-05-29, `"x86/mm: Improve bitops in vcpumask_to_pcpumask()"`) replaced `while (vmask) { vcpu_id = ffsl(vmask) - 1; ... }` with `for_each_set_bit(vcpu_id, vmask)`, leaving `if ( (vcpu_id >= d->max_vcpus) ) return 0; if ( (v = d->vcpu[vcpu_id]) == NULL )` unchanged without `domain_vcpu()` / `array_index_nospec()`.
  - `xsa-history.tsv`: `-` for `xen/arch/x86/mm.c`.
  - Tracker `/srv/qubes-lab/tracker`: reported for `r44` in `work/XF44-0113/FINDINGS.md` (`X44-0113-03`); absent from `advisories/` and `docs/`.

- **Comparison with `r44`:**
  - Same missing `array_index_nospec()` / `domain_vcpu()` in `r44` (`xen/arch/x86/mm.c:3441`, with `for_each_set_bit` refactor from `78ce2be733`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:vcpumask_to_pcpumask` top hits checked: `xenctl_bitmap_to_cpumask` (`common/bitmap.c:448`, domctl/sysctl only), `vpmask_set` (`hvm/viridian/viridian.c:553`, checks `vp >= HVM_MAX_VCPUS` then `__set_bit(vp, vpmask->mask)` without nospec — HVM viridian, off by default on Qubes Linux VMs).
  - `xenidx.py query --tree r43 "indexing domain vcpu array with guest bitmap without array_index_nospec"` top hits checked: `domain_vcpu` (`include/xen/sched.h:1045`, properly hardened), `vcpumask_to_pcpumask` (`:3411`, this lead), `choose_hwdom_vcpu` (`cpu/vpmu.c:149`, uses `array_index_nospec`).
  - Direct grep of `->vcpu[` in `xen/arch/x86/` also noted unhardened guest-controlled `d->vcpu[...]` sites outside this chunk in `xen/arch/x86/hvm/dm.c:306` (`data->vcpuid`, stubdom `XEN_DMOP`), `xen/arch/x86/cpu/vpmu.c:570,618` (`params->vcpu`), and `xen/arch/x86/hvm/hvm.c:4732,4754` (altp2m notify `vcpu_id`).

- **Optional features / parameters:**
  - `CONFIG_SPECULATIVE_HARDEN_ARRAY=y` in `trees/r43/xen/.config` (enabled by default in Qubes Xen builds; guest cannot disable).
  - PV64 stub domain (`LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2326`, enabled for every HVM qube in `qubes-core-admin/templates/libvirt/xen.xml:196-202`).

- **Ratings:**
  - `defect: medium` — Missing Spectre v1 `array_index_nospec()` / `domain_vcpu()` on a guest-controlled array index in a build with `CONFIG_SPECULATIVE_HARDEN_ARRAY=y`.
  - `trigger under Qubes defaults: high` — Reachable directly from every default 1-vCPU PV64 stub domain with zero additional configuration.

---

## LEAD X43-0040-04 | xen/arch/x86/mm.c:4239 | do_mmu_update() MMU_MACHPHYS_UPDATE allows foreigndom=DOMID_IO under dummy XSM, letting any PV64 stubdom overwrite global dom_io M2P entries

- **Path from attacker to line:**
  1. Any unprivileged PV64 guest (including any default 1-vCPU Qubes PV64 stub domain, with zero PCI devices and empty `iomem_caps`) calls `HYPERVISOR_mmu_update(ureqs, count, pdone, DOMID_IO)` (`xen/include/hypercall-defs.c:231` -> `do_mmu_update()` at `xen/arch/x86/mm.c:3989`).
  2. `foreigndom = DOMID_IO` (`0x7ff1`): `pt_dom = foreigndom >> 16` is `0`, so `pt_owner = d` (`currd`).
  3. At `xen/arch/x86/mm.c:4055`, `pg_owner = get_pg_owner((uint16_t)DOMID_IO)` (`xen/common/page_alloc.c:2697-2698`) returns `rcu_lock_domain(dom_io)`.
  4. In the request array `ureqs`, the guest supplies `req.ptr = (mfn << PAGE_SHIFT) | MMU_MACHPHYS_UPDATE` and arbitrary 64-bit `req.val = attacker_gpfn`.
  5. `do_mmu_update()` enters `case MMU_MACHPHYS_UPDATE:` (`xen/arch/x86/mm.c:4220-4258`):
     - `:4221` `d != pt_owner` is false (`pt_owner == d`).
     - `:4227` `paging_mode_translate(dom_io)` is false.
     - `:4239` `xsm_mmu_update(XSM_TARGET, d, NULL, dom_io, xsm_needed)` calls `xen/include/xsm/dummy.h:651-662` (active because `# CONFIG_XSM is not set` in Qubes OS), which skips `xsm_default_action(action, d, f)` whenever `f == dom_io` and skips `t` because `t == NULL`, returning `0`.
     - `:4245` `get_page_from_mfn(mfn, dom_io)` succeeds for every MFN assigned to `dom_io` by `assign_io_page()` at boot (`xen/arch/x86/mm.c:269-343`: all low-1 MiB MFNs `0x00..0xff` and every non-RAM E820 hole below `max_page`, each having `page_get_owner(page) == dom_io` and `count_info = PGC_allocated | 1`).
     - `:4254` `set_gpfn_from_mfn(mfn_x(mfn), gpfn)` (`xen/arch/x86/x86_64/mm.c:1357-1377`) checks only `d == dom_cow` and unconditionally executes `machine_to_phys_mapping[mfn] = gpfn;`.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/mm.c:4220-4258
        case MMU_MACHPHYS_UPDATE:
            if ( unlikely(d != pt_owner) )
            {
                rc = -EPERM;
                break;
            }

            if ( unlikely(paging_mode_translate(pg_owner)) )
            {
                rc = -EINVAL;
                break;
            }

            mfn = maddr_to_mfn(req.ptr);
            gpfn = req.val;

            xsm_needed |= XSM_MMU_MACHPHYS_UPDATE;
            if ( xsm_needed != xsm_checked )
            {
                rc = xsm_mmu_update(XSM_TARGET, d, NULL, pg_owner, xsm_needed);
                if ( rc )
                    break;
                xsm_checked = xsm_needed;
            }

            page = get_page_from_mfn(mfn, pg_owner);
            if ( unlikely(!page) )
            {
                gdprintk(XENLOG_WARNING,
                         "Could not get page for mach->phys update\n");
                rc = -EINVAL;
                break;
            }

            set_gpfn_from_mfn(mfn_x(mfn), gpfn);
            paging_mark_pfn_dirty(pg_owner, _pfn(gpfn));

            put_page(page);
            break;
  ```
  ```c
  // xen/include/xsm/dummy.h:651-662
  static XSM_INLINE int cf_check xsm_mmu_update(
      XSM_DEFAULT_ARG struct domain *d, struct domain *t,
      struct domain *f, uint32_t flags)
  {
      int rc = 0;
      XSM_ASSERT_ACTION(XSM_TARGET);
      if ( f != dom_io )
          rc = xsm_default_action(action, d, f);
      if ( evaluate_nospec(t) && !rc )
          rc = xsm_default_action(action, d, t);
      return rc;
  }
  ```
  - `xsm/dummy.h:657` exempts `f == dom_io` from `xsm_default_action` solely because `MMU_NORMAL_PT_UPDATE` -> `get_page_from_l1e()` (`xen/arch/x86/mm.c:886-900`) enforces per-MFN `iomem_access_permitted()`. `MMU_MACHPHYS_UPDATE` has neither a `pg_owner == dom_io` rejection nor an `iomem_access_permitted()` check, and `xsm_mmu_update` ignores `XSM_MMU_MACHPHYS_UPDATE` in `flags` (unlike `flask_mmu_update` at `xen/xsm/flask/hooks.c:1786-1790`, which checks `MMU__UPDATEMP` on `dom_io`).
  - Consequences:
    - `shown` (global M2P corruption of all `dom_io` frames): Every `dom_io` MFN (MFNs `0x00..0xff` in the low 1 MiB plus every non-RAM E820 hole below `max_page`, including BIOS, EBDA, ACPI, VGA, and PCI MMIO regions) was initialized to `INVALID_M2P_ENTRY` by `assign_io_page()` (`mm.c:271`). Any unprivileged PV64 guest can overwrite `machine_to_phys_mapping[mfn]` for all of those MFNs with arbitrary 64-bit values (`0`, valid `dom0` PFNs, `SHARED_M2P_ENTRY`, etc.).
    - `shown` (high-bandwidth, lossless cross-domain covert channel / shared R/W memory across isolated PV64 stubdomains): Every PV64 guest kernel maps the global M2P table read-only at `RO_MPT_VIRT_START` (`fill_ro_mpt()` at `mm.c:3368`, active unless `VM_ASSIST(m2p_strict)` is set, and even with `m2p_strict`, kernel mode keeps `RO_MPT_VIRT_START` mapped; `zap_ro_mpt()` only affects `guest_table_user` at `mm.c:3727-3728`). Two completely isolated Qubes PV64 stubdomains (e.g., `sys-net-dm` and `vault-dm`) can directly write and read arbitrary 64-bit data across all `dom_io` M2P slots (at least 2 KiB in MFNs `0..0xff` alone, plus all non-RAM holes `< max_page`), violating Xen and Qubes inter-domain isolation.
    - `inferred` (`dom0` PV64 M2P confusion): Qubes `dom0` runs as a PV64 Linux domain reading `machine_to_phys_mapping[mfn]` to distinguish non-RAM/MMIO frames (`INVALID_P2M_ENTRY`) from `dom0` RAM PFNs; overwriting `dom_io` M2P entries corrupts `dom0`'s global M2P view of low-1 MiB, ACPI, and PCI MMIO MFNs (and Xen's own MCE handler `get_gpfn_from_mfn` at `arch/x86/cpu/mcheck/mcaction.c:86`).

- **Preconditions under Qubes defaults:**
  - Any unprivileged PV64 domain (every default 1-vCPU Qubes PV64 stub domain, such as `sys-net-dm`, `sys-usb-dm`, or any HVM qube's stub domain), under default `# CONFIG_XSM is not set` (`trees/r43/xen/.config`). Requires zero PCI devices, zero `iomem_caps`, and only 1 vCPU.

- **Decisive observation for a lab test:**
  - From an unprivileged default PV64 stub domain with empty `iomem_caps`, read `machine_to_phys_mapping[0]` (via `RO_MPT_VIRT_START`, observing `INVALID_M2P_ENTRY` = `~0UL`), execute `HYPERVISOR_mmu_update` with `foreigndom = DOMID_IO`, `req.ptr = (0UL << PAGE_SHIFT) | MMU_MACHPHYS_UPDATE`, `req.val = 0x12345678`, verify return code `0`, and observe `machine_to_phys_mapping[0] == 0x12345678` from both a second isolated PV64 stub domain and PV64 `dom0`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **unfixed**. Both `xen/arch/x86/mm.c` (`MMU_MACHPHYS_UPDATE`) and `xen/include/xsm/dummy.h` (`xsm_mmu_update`: `if ( f != dom_io )`) are unchanged since commit `aaba7a677dfc` (2013-01-11).
  - `xsa-history.tsv`: `-` for `xen/arch/x86/mm.c`.
  - Tracker `/srv/qubes-lab/tracker`: reported for `r44` in `work/XF44-0113/FINDINGS.md` (`X44-0113-04`); absent from `advisories/` and `docs/`. Earlier `work/FINDINGS-R2-CORE-A2/docs.patch:5740` only tested `MMU_MACHPHYS_UPDATE` with `foreigndom = target_hvm` (refused by `paging_mode_translate`), never `DOMID_IO`.

- **Comparison with `r44`:**
  - Identical vulnerable code in `r44` (`xen/arch/x86/mm.c:4236` and `xen/include/xsm/dummy.h:652`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:do_mmu_update` top hits checked: `do_mmuext_op` (`:3453`, `xsm_mmuext_op` checks `xsm_default_action` on `dom_io` without exemption), `__do_update_va_mapping` (`:4473`, calls `xsm_update_va_mapping` without `dom_io` exemption AND `mod_l1_entry` -> `get_page_from_l1e` checks `iomem_access_permitted`), `ptwr_emulated_update` (`pv/ro-page-fault.c:69`, `pg_owner == d`), `mod_l1_entry` (`:2156`, checks `iomem_access_permitted` via `get_page_from_l1e`).
  - `xenidx.py query --tree r43 "machphys or m2p update on dom_io skipping xsm permission check"` top hits checked: `xsm_mmu_update` (`include/xsm/dummy.h:651` — the ONLY hook in `dummy.h` containing `dom_io`, verified by `grep dom_io xen/include/xsm/dummy.h`), `xatp_permission_check` (`common/memory.c:1109`), `do_domctl` (`common/domctl.c:323`).
  - Result: `xsm_mmu_update` in `xen/include/xsm/dummy.h:657` is the sole `dom_io` exemption in `dummy.h`, and `MMU_MACHPHYS_UPDATE` is the sole path under `xsm_mmu_update` that skips `iomem_access_permitted()`.

- **Optional features / parameters:**
  - `CONFIG_XSM`: `# CONFIG_XSM is not set` in `trees/r43/xen/.config` (dummy XSM policy is the Qubes and Xen default; guest cannot change it).
  - PV64 stub domain (`LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2326`, launched for every HVM qube including default `sys-net` and `sys-usb` per `qubes-core-admin/templates/libvirt/xen.xml:196-202`).
  - `VM_ASSIST(m2p_strict)`: off by default, opt-in per domain (`xen/arch/x86/mm.c:3367,3727`), and even when set only affects `guest_table_user` (kernel mode still maps `RO_MPT_VIRT_START`).

- **Ratings:**
  - `defect: high` — Missing authorization check allows any unprivileged PV64 guest to write arbitrary 64-bit values to global host M2P entries for all `dom_io` frames under default dummy XSM.
  - `trigger under Qubes defaults: high` — Triggerable directly with zero special preconditions by any default 1-vCPU Qubes PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, any HVM stubdom).

---

## LEAD X43-0040-05 | xen/arch/x86/mm.c:3123 | _get_page_type() performs non-atomic type_info |= PGT_validated racing with get_page_from_l1e() set_bit(_PGT_non_coherent) on HVM/PVH pages

- **Path from attacker to line:**
  1. Path A (non-atomic RMW in `_get_page_type`): An HVM or PVH guest (or its stub domain acting on it) calls any hypercall that acquires `PGT_writable_page` on an HVM/PVH page with initial `type_info == 0` — e.g., `GNTTABOP_map_grant_ref` (`xen/common/grant_table.c:1195,1217`), `GNTTABOP_copy` (`grant_table.c:3044`), `EVTCHNOP_init_control` (`xen/common/event_fifo.c:431`), `VCPUOP_register_vcpu_info` (`xen/common/domain.c:1576`), or `XENMEM_acquire_resource` (`xen/common/memory.c:1980`) -> `get_page_type(page, PGT_writable_page)` (`xen/arch/x86/mm.c:3159`) -> `_get_page_type()` (`:2896`) -> non-atomic `page->u.inuse.type_info |= PGT_validated;` (`:3123`).
  2. Path B (concurrent atomic `set_bit` without type ref): Concurrently on another pCPU, the HVM domain's PV64 stub domain (`l1e_owner != pg_owner`, `paging_mode_external(pg_owner) == true`) maps the same HVM page writable with Write-Combining (`_PAGE_WC | _PAGE_RW`) via `HYPERVISOR_mmu_update` (`do_mmu_update()` at `mm.c:4145` -> `mod_l1_entry()` -> `get_page_from_l1e()` at `mm.c:1006-1031`) or `HYPERVISOR_update_va_mapping_otherdomain`. Because `l1e_owner != pg_owner && paging_mode_external(pg_owner)`, `write` at `:1006-1007` is `false`, so `get_page_from_l1e()` does NOT call `get_page_type()` yet still executes `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` at `:1031` when `!boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP)`.

- **What the attacker controls and what goes wrong:**
  ```c
  // xen/arch/x86/mm.c:3116-3123 (_get_page_type)
    /*
     * No special validation needed for writable or shared pages.  Page
     * tables and GDT/LDT need to have their contents audited.
     *
     * per validate_page(), non-atomic updates are fine here.
     */
    if ( type == PGT_writable_page || type == PGT_shared_page )
        page->u.inuse.type_info |= PGT_validated;
  ```
  ```c
  // xen/arch/x86/mm.c:1006-1031 (get_page_from_l1e)
    write = (l1f & _PAGE_RW) &&
            ((l1e_owner == pg_owner) || !paging_mode_external(pg_owner));
    if ( write && !get_page_type(page, PGT_writable_page) )
    ...
    if ( !boot_cpu_has(X86_FEATURE_XEN_SELFSNOOP) &&
         (l1f & (PAGE_CACHE_ATTRS | _PAGE_RW)) == (_PAGE_WC | _PAGE_RW) )
        set_bit(_PGT_non_coherent, &page->u.inuse.type_info);
  ```
  - `_get_page_type()` assumes exclusive write access to `page->u.inuse.type_info` while validate-locked (`:3025-3028,3120`), so `:3123` uses a non-atomic read-modify-write (`|= PGT_validated`).
  - `shown` (lost `_PGT_non_coherent` update): Because `get_page_from_l1e()` at `:1031` does not hold a type reference for foreign mappings of `paging_mode_external` pages, `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` can interleave between the load and store of `page->u.inuse.type_info |= PGT_validated;` at `:3123`. The non-atomic store writes back the stale value with `_PGT_non_coherent == 0`, silently losing the flag.
  - `inferred` (XSA-402 cache-coherency bypass): When the HVM page is later freed back to the heap, `cleanup_page_mappings()` (`mm.c:2509`) tests `__test_and_clear_bit(_PGT_non_coherent, &page->u.inuse.type_info)` and skips `cache_flush()`, leaving dirty non-coherent cache lines for a page subsequently reallocated to another domain or Xen on non-Self-Snoop (AMD) CPUs.

- **Preconditions under Qubes defaults:**
  - Requires a host CPU without `X86_FEATURE_XEN_SELFSNOOP` (standard on AMD CPUs; Intel CPUs typically advertise Self-Snoop).
  - Requires a compromised PV64 stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM stub domain) and its HVM target domain concurrently executing a foreign `_PAGE_WC | _PAGE_RW` mapping and a `get_page_type(PGT_writable_page)` hypercall on the same initial-`type_info == 0` page across two pCPUs.

- **Decisive observation for a lab test:**
  - On an AMD host (`!X86_FEATURE_XEN_SELFSNOOP`), race `get_page_from_l1e()` (`_PAGE_WC | _PAGE_RW`, foreign mapping of an HVM target page) against `_get_page_type(page, PGT_writable_page)` (`type_info == 0`); observe `page->u.inuse.type_info` completing with `PGT_validated` set and `PGT_non_coherent` clear despite the `_PAGE_WC | _PAGE_RW` mapping succeeding, causing `cleanup_page_mappings()` (`mm.c:2509`) to omit `cache_flush()`.

- **Duplicate search:**
  - Newest upstream `/srv/qubes-lab/repos/xen` (`119f9b8f47`): **unfixed** (identical non-atomic `page->u.inuse.type_info |= PGT_validated;` at `mm.c:3136` and `set_bit(_PGT_non_coherent, ...)` in `get_page_from_l1e()`).
  - `xsa-history.tsv`: `-` for `xen/arch/x86/mm.c` (incomplete XSA-402 `c1c9cae3a9` concurrency fix).
  - Tracker `/srv/qubes-lab/tracker`: the caller side (`get_page_from_l1e:1027` in `r44`) was reported in `work/XF44-0111/FINDINGS.md` (`X44-0111-01`); this lead records the `_get_page_type:3123` half in `r43`. Absent from `advisories/` and `docs/`.

- **Comparison with `r44`:**
  - Identical vulnerable code in `r44` (`xen/arch/x86/mm.c:3122`).

- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:_get_page_type` and `xenidx.py query --tree r43 "non-atomic update to page type_info racing with set_bit PGT_non_coherent"` top hits checked: `_put_page_type` (`:2787`, uses `cmpxchg`), `_put_final_page_type` (`:2747`, non-atomic `--`/`|=` only on PV page-table pages, never HVM), `validate_page` (`:2609`, non-atomic `|=`/`= 0` only on PV page-table/segdesc pages).
  - Inside `_get_page_type`: `:3113` (`page->u.inuse.type_info &= ~PGT_non_coherent;`) would be a sibling for `PGT_shared_page` on HVM pages if `CONFIG_MEM_SHARING` were enabled, but `# CONFIG_MEM_SHARING is not set` in `r43`.

- **Optional features / parameters:**
  - `X86_FEATURE_XEN_SELFSNOOP`: hardware-dependent (absent on AMD CPUs, generally present on Intel CPUs; guest cannot change it).
  - HVM qube with PV64 stub domain: default for PCI driver domains (`sys-net`, `sys-usb`) and HVM qubes in Qubes OS (`qubes-core-admin/qubes/vm/qubesvm.py:262-263`, `templates/libvirt/xen.xml:196-202`).

- **Ratings:**
  - `defect: high` — Concurrency bug violating `_get_page_type`'s single-writer assumption on `type_info`, silently losing the XSA-402 `_PGT_non_coherent` flag.
  - `trigger under Qubes defaults: medium` — Reachable on default Qubes AMD systems from a compromised PV64 stub domain and its HVM target, gated by a tight cross-CPU race window.
