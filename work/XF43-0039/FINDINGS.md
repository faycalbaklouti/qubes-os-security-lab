# Findings: X43-0039 (`xen/arch/x86/mm.c:1409-2893`, tree `r43`)

## LEAD X43-0039-01 | xen/arch/x86/mm.c:2773 | `_put_final_page_type` sets `PGT_validated` on `-EINTR` for `PGT_partial` L3/L4 page tables

- **Path from attacker:** PV64 guest hypercall `do_mmuext_op` (`xen/arch/x86/mm.c:3465` -> `3583` `MMUEXT_PIN_L3_TABLE`/`MMUEXT_PIN_L4_TABLE` or continuation `put_old_guest_table` at `mm.c:3186`) -> `_put_page_type(page, PTF_preemptible | PTF_partial_set, NULL)` (`mm.c:2787`) -> `_put_final_page_type(page, x, true, NULL)` (`mm.c:2842`) -> `devalidate_page(page, x, true)` (`mm.c:2750`) -> `demote_l3_table` (`mm.c:2726`) or `demote_l4_table` (`mm.c:2730`) -> `put_page_from_l[34]e` (`mm.c:1931,1976`) -> `put_pt_page` (`mm.c:1261`) -> `_put_page_type(child, PTF_partial_set | PTF_preemptible, page)` (`mm.c:2787`, returning `-EINTR` at `mm.c:2891`).
- **Attacker control and defect:** The guest supplies an L3 or L4 table with slot 511 (`L*_PAGETABLE_ENTRIES - 1`) referencing a child page table that leaves the parent in `PGT_partial` with `nr_validated_ptes == 511` and `partial_flags == PTF_partial_set` (e.g., promotion failed or preempted inside slot 511's child at `mm.c:1610-1635` or `1801-1830`). During partial teardown, `demote_l3_table` (`mm.c:1925`) and `demote_l4_table` (`mm.c:1972`) start at `i = 511`. If a concurrent vCPU contends on the child's `type_info` (via `_get_page_type`, `mm.c:3006`) while `hypercall_preempt_check()` (`xen/include/xen/sched.h:909`, includes `local_events_need_delivery()`) is true, `_put_page_type` fails `cmpxchg` (`mm.c:2838`) and returns `-EINTR` (`mm.c:2891`). Because `i == 511`, `i < L*_PAGETABLE_ENTRIES - 1` is false, so `-EINTR` is not converted to `-ERESTART`:
  ```c
  // xen/arch/x86/mm.c:1956-1962 (demote_l3_table; identical in demote_l4_table:1987-1992)
  else if ( rc == -EINTR && i < L3_PAGETABLE_ENTRIES - 1 )
  {
      page->nr_validated_ptes = i + !(partial_flags & PTF_partial_set);
      page->partial_flags = partial_flags;
      rc = -ERESTART;
  }
  return rc > 0 ? 0 : rc;
  ```
  `_put_final_page_type` then restores `PGT_validated` without checking whether `type` carried `PGT_partial`:
  ```c
  // xen/arch/x86/mm.c:2768-2774
  else if ( rc == -EINTR )
  {
      ASSERT((page->u.inuse.type_info &
              (PGT_count_mask|PGT_validated|PGT_partial)) == 1);
      smp_wmb();
      page->u.inuse.type_info |= PGT_validated;
  }
  ```
  - **Consequences:**
    - `shown`: A `PGT_partial` L3 or L4 page table whose slot 511 points to an unvalidated child table is marked `PGT_validated` (and for L4, without `init_xen_l4_slots` at `mm.c:1842` having populated Xen slots 256..271).
    - `shown`: `_put_page_type` (`mm.c:2843`) drops the `PGT_partial` ref and `put_old_guest_table` (`mm.c:3194`) clears `old_guest_table_partial`, leaving the table globally visible as `PGT_validated`.
    - `inferred`: Another vCPU can pin/install the falsely validated L3/L4 while the unvalidated child becomes `PGT_writable_page`, bypassing PV page-table validation and enabling arbitrary host physical memory access.
- **Preconditions under Qubes defaults:** Requires a PV64 domain (`CONFIG_PV=y`, XSM dummy allows self MMU hypercalls) with at least 2 vCPUs to cause concurrent `cmpxchg` contention on slot 511's child `type_info`. Under Qubes OS defaults, AppVMs/driver domains are PVH/HVM, and PV64 Linux stub domains are configured with `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2329`), so no default untrusted Qubes domain has >= 2 PV64 vCPUs. Unknown: whether any custom Qubes configuration or future stubdom sets `max_vcpus > 1`.
- **Decisive lab observation:** On a 2-vCPU PV64 domain, trigger partial teardown of an L3/L4 table at `nr_validated_ptes == 511, partial_flags == PTF_partial_set` while a second vCPU contends on the slot-511 child's `type_info` with preemption pending, and observe the parent page's `type_info` transitioning from `PGT_partial` to `PGT_validated` while the slot-511 child is unvalidated.
- **Duplicate search:**
  - Newest upstream (`dev-qubes` `/srv/qubes-lab/repos/xen`): unfixed; `git log -L` shows last logic changes in XSA-299 (`4e70f4476c`, `c40b33d726`) and cleanup `c663d0c815`.
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
  - Tracker (`/srv/qubes-lab/tracker`): already tracked from the r44 wave as `X44-0112-01` (verified in `work/XV-012/VERIFY.md:94`, also noted in `work/XF44-0113/FINDINGS.md:165`).
- **Other tree (`r44`):** Identical defective logic in `r44/xen/arch/x86/mm.c` (`demote_l3_table`, `demote_l4_table`, `_put_final_page_type`).
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:_put_final_page_type -k 10` and `similar r43:xen/arch/x86/mm.c:demote_l4_table -k 10`: checked `demote_l2_table` (`mm.c:1908` — same `i < L2_PAGETABLE_ENTRIES - 1` pattern, unreachable with `CONFIG_PV_LINEAR_PT=n` because L1 tables are never partial), `validate_page` (`mm.c:2655` — clears `PGT_count_mask` instead of setting `PGT_validated`), `_put_page_type` (`mm.c:2842`), `devalidate_page` (`mm.c:2689`).
  - `xenidx.py query --tree r43 "restore PGT_validated on EINTR during partial page table devalidation" -k 10` plus caller check of `devalidate_page`: `relinquish_memory` (`xen/arch/x86/domain.c:2314`) has the same `case -EINTR: page->u.inuse.type_info |= PGT_validated;` pattern, but only runs while the domain is dying with vCPUs paused. External caller `put_old_guest_table` (`mm.c:3194`) also mishandles `-EINTR` when `old_guest_table_partial == true` (tracked in `XF44-0113`).
- **Optional features/modes:**
  - `CONFIG_PV=y` (`r43/xen/.config`: enabled by Qubes; guest cannot change).
  - `max_vcpus >= 2` on a PV64 domain (Qubes default PV64 stubdom: `max_vcpus = 1` at `tools/libs/light/libxl_dm.c:2329`; guest cannot change).
  - `CONFIG_PV_LINEAR_PT`: disabled (`r43/xen/.config`; prevents `demote_l2_table` variant; guest cannot change).
  - `CONFIG_XSM`: disabled (`r43/xen/.config`; dummy policy allows self MMUEXT ops).
- **Ratings:**
  - `defect: high` — unconditionally promotes a `PGT_partial` page table containing an unvalidated child (and uninitialized Xen L4 slots) to `PGT_validated`.
  - `trigger under Qubes defaults: low` — requires >= 2 PV64 vCPUs, whereas default Qubes PV64 stub domains have `max_vcpus = 1`.

---

## LEAD X43-0039-02 | xen/arch/x86/mm.c:1608 | `promote_l3_table` and `promote_l4_table` skip `old_guest_table` transfer and `partial_flags` at slot 0, overwriting `old_guest_table` and leaking page references

- **Path from attacker:** PV64 guest hypercall `do_mmuext_op` (`mm.c:3583` `MMUEXT_PIN_L4_TABLE` / `MMUEXT_PIN_L3_TABLE` or `new_guest_cr3` at `mm.c:3350` or `do_mmu_update` -> `mod_l4_entry` at `mm.c:2427`) -> `_get_page_type` (`mm.c:3133`) -> `validate_page` (`mm.c:2631,2635`) -> `promote_l4_table` (`mm.c:1759`) -> `get_page_from_l4e` (`mm.c:1785`) -> `get_page_and_type_from_mfn` (`mm.c:1059`) -> `promote_l3_table` (`mm.c:1509`) -> `get_page_from_l3e` (`mm.c:1583`) -> `promote_l2_table` (`mm.c:1410`).
- **Attacker control and defect:** The guest supplies the entries of unvalidated L4, L3, and L2 pages. Both `promote_l3_table` (`mm.c:1592,1608`) and `promote_l4_table` (`mm.c:1799`) gate `-EINTR` partial-state preservation and error `old_guest_table` transfer on `if ( i )`, ignoring the `i == 0` case:
  ```c
  // xen/arch/x86/mm.c:1604-1636 (promote_l3_table)
  if ( rc < 0 && rc != -ERESTART && rc != -EINTR )
  {
      if ( i )
      {
          page->nr_validated_ptes = i;
          page->partial_flags = partial_flags;
          if ( current->arch.old_guest_table ) { ... }
          current->arch.old_guest_ptpg = NULL;
          current->arch.old_guest_table = page;
          current->arch.old_guest_table_partial = true;
      }
  }
  ```
  ```c
  // xen/arch/x86/mm.c:1799-1832 (promote_l4_table)
  if ( i )
  {
      page->nr_validated_ptes = i;
      page->partial_flags = partial_flags;
      if ( rc == -EINTR )
          rc = -ERESTART;
      else
      {
          if ( current->arch.old_guest_table )
          {
              if ( current->arch.old_guest_table == l4e_get_page(l4e) )
              {
                  ASSERT(current->arch.old_guest_table_partial);
                  page->partial_flags = PTF_partial_set;
              }
              else
                  ASSERT_UNREACHABLE();
          }
          current->arch.old_guest_ptpg = NULL;
          current->arch.old_guest_table = page;
          current->arch.old_guest_table_partial = true;
      }
  }
  ```
  This breaks reference accounting in two ways:
  1. **Zero-preemption 1-vCPU `old_guest_table` overwrite (`L4[0]=L3_a`, `L4[1]=L3_b`, `L3_b[0]=L2_b`, `L2_b[0]=valid_L1`, `L2_b[1]=invalid`):** `promote_l2_table(L2_b)` fails at `i = 1 > 0` and sets `current->arch.old_guest_table = L2_b`; `get_page_and_type_from_mfn(L2_b)` retains its general ref (`mm.c:1111`). `promote_l3_table(L3_b)` is at `i = 0`, so `if ( i )` (`mm.c:1608`) is false and `old_guest_table` remains `L2_b` instead of transferring to `L3_b`. Returning to `promote_l4_table(L4)` at `i = 1`, `old_guest_table` (`L2_b`) does not equal `l4e_get_page(l4e)` (`L3_b`): line `1826` hits `ASSERT_UNREACHABLE()`, and line `1829` overwrites `current->arch.old_guest_table = L4` without cleaning up `L2_b`.
  2. **Preempted slot-0 `partial_flags` leak:** When `promote_l3_table` or `promote_l4_table` resumes at `i == 0` with `partial_flags == PTF_partial_set` (holding a retained general ref on slot 0's child), any `-EINTR` (`mm.c:1592,1799`) or `-EINVAL` where `old_guest_table` is not slot 0's direct child (including 1-vCPU `L4[0] -> L3[0] -> L2` failing in `L2`, or a 2-vCPU type change on slot 0's child) skips `if ( i )`; `validate_page` (`mm.c:2658,2669`) clears `type_info`, while `get_page_and_type_from_mfn` (`mm.c:1109`) retains the child's general ref whenever `partial_set` is set.
  - **Consequences:**
    - `shown`: On debug builds, a single 1-vCPU `MMUEXT_PIN_L4_TABLE` call triggers `ASSERT_UNREACHABLE()` at `mm.c:1826` (host panic).
    - `shown`: On release builds (Qubes), each call permanently leaks a general page reference on `L2_b` (path 1, deterministic on 1 vCPU with no preemption) or on `L3` (path 2), and path 1 strands `L2_b` in `PGT_partial`.
    - `inferred`: Repeating path 1 across pages of a compromised PV64 stub domain makes those pages permanently unfreeable on domain destruction, producing zombie stub domains and cumulative host RAM exhaustion across HVM qube restarts.
- **Preconditions under Qubes defaults:** Single-vCPU PV64 domain (`CONFIG_PV=y`, `CONFIG_XSM=n`). Directly reachable by any compromised Qubes PV64 HVM Linux stub domain (`max_vcpus = 1`) with no race and no preemption required (path 1).
- **Decisive lab observation:** From a 1-vCPU PV64 stub domain, invoke `MMUEXT_PIN_L4_TABLE` on the 3-level hierarchy (`L4[0]=valid L3`, `L4[1]=L3_b`, `L3_b[0]=L2_b`, `L2_b[0]=valid L1`, `L2_b[1]=invalid`) and observe `L2_b`'s general refcount (`count_info`) increasing permanently by 1 per call (and remaining > 0 after domain shutdown, preventing domain cleanup), or `ASSERT_UNREACHABLE` panic on a debug hypervisor.
- **Duplicate search:**
  - Newest upstream (`dev-qubes` `/srv/qubes-lab/repos/xen`): unfixed (`mm.c:1673,1868` in `dev-qubes`); `git log -L` shows last changes in XSA-299 (`3c15a2d8cc`, `c40b33d726`, `4e70f4476c`) and `704fa15328`.
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
  - Tracker (`/srv/qubes-lab/tracker`): slot-0 `partial_flags` leak path is tracked from the r44 wave as `X44-0112-02` (`work/XV-012/VERIFY.md:106`); the zero-preemption 1-vCPU `L4[1]->L3_b[0]->L2_b` overwrite (`ASSERT_UNREACHABLE` at `mm.c:1826` + `old_guest_table` clobber) extends that same `if ( i )` root cause without requiring preemption or multi-vCPU races.
- **Other tree (`r44`):** Identical defective logic in `r44/xen/arch/x86/mm.c` (`promote_l3_table`, `promote_l4_table`).
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:promote_l3_table -k 10`: checked `promote_l4_table` (included above), `promote_l2_table` (`mm.c:1462,1473` — same `if ( i )`, but L1 promotion is non-preemptible and never sets `old_guest_table` or `partial_flags` when `CONFIG_PV_LINEAR_PT=n`), `promote_l1_table` (cleans up inline), `mod_l[34]_entry` (uses `PTF_defer` without `partial_flags`).
  - `xenidx.py query --tree r43 "old_guest_table partial_flags skipped at slot zero leaking page reference" -k 10`: checked `put_old_guest_table` (`mm.c:3179`, external chunk) and `vcpu_destroy_pagetables` (`mm.c:3218`). No other slot-0 `if ( i )` pattern exists in this chunk.
- **Optional features/modes:**
  - `CONFIG_PV=y` (`r43/xen/.config`: enabled by Qubes; guest cannot change).
  - PV64 stub domain (`max_vcpus = 1` at `tools/libs/light/libxl_dm.c:2329` suffices; guest cannot change).
  - `CONFIG_DEBUG`: disabled in Qubes `r43/xen/.config` (so release builds leak refs rather than panicking at `mm.c:1826`).
  - `CONFIG_XSM`: disabled (`r43/xen/.config`; dummy policy allows self MMUEXT ops).
- **Ratings:**
  - `defect: high` — deterministically triggers `ASSERT_UNREACHABLE()` on debug builds and permanently leaks page references / strands `PGT_partial` on release builds.
  - `trigger under Qubes defaults: high` — 100% deterministic on a 1-vCPU PV64 stub domain with a single hypercall and no races or preemption.

---

## LEAD X43-0039-03 | xen/arch/x86/mm.c:1998 | `demote_l4_table` decrements `d->arch.pv.nr_l4_pages` on partial-promotion teardown without a matching increment

- **Path from attacker:** PV64 guest hypercall `do_mmuext_op` (`mm.c:3583` `MMUEXT_PIN_L4_TABLE` on an L4 page where slot 0 is valid and slot 1 is invalid) -> `promote_l4_table` (`mm.c:1759`, fails at `i = 1`, queues `old_guest_table = page`) -> continuation `put_old_guest_table` (`mm.c:3186`) -> `_put_page_type` (`mm.c:2787`) -> `_put_final_page_type` (`mm.c:2747`) -> `devalidate_page` (`mm.c:2730`) -> `demote_l4_table` (`mm.c:1965,1998`).
- **Attacker control and defect:** `promote_l4_table` only increments `d->arch.pv.nr_l4_pages` after validating all entries (`rc == 0`), whereas `demote_l4_table` decrements it whenever demotion succeeds (`rc >= 0`), including when tearing down a `PGT_partial` L4 that failed during promotion and never reached line `1844`:
  ```c
  // xen/arch/x86/mm.c:1840-1845 (promote_l4_table)
  if ( !rc )
  {
      init_xen_l4_slots(pl4e, l4mfn,
                        d, INVALID_MFN, VM_ASSIST(d, m2p_strict));
      atomic_inc(&d->arch.pv.nr_l4_pages);
  }
  ```
  ```c
  // xen/arch/x86/mm.c:1996-2000 (demote_l4_table)
  if ( rc >= 0 )
  {
      atomic_dec(&d->arch.pv.nr_l4_pages);
      rc = 0;
  }
  ```
  - **Consequences:**
    - `shown`: Each failed partial L4 promotion (at `i >= 1`) decrements `d->arch.pv.nr_l4_pages` by 1 without a prior increment, allowing a PV64 guest to drive `nr_l4_pages` to `0` or arbitrary negative values.
    - `inferred`: In `arch_set_info_guest` (`xen/arch/x86/domain.c:1348`), the toolstack checks `atomic_read(&d->arch.pv.nr_l4_pages)` when enabling `VMASST_TYPE_m2p_strict` on another domain (`d != current->domain`), so a zeroed counter skips the `fill_ro_mpt` scan; no direct host memory corruption or crash from an already-running guest was established.
- **Preconditions under Qubes defaults:** Single-vCPU PV64 stub domain (`CONFIG_PV=y`, `CONFIG_XSM=n`) triggers the counter underflow deterministically in one hypercall. Downstream effect at `domain.c:1348` additionally requires a subsequent dom0/toolstack `XEN_DOMCTL_setvcpucontext` enabling `m2p_strict` on that domain (not normal after stubdom boot).
- **Decisive lab observation:** From a 1-vCPU PV64 stub domain, call `MMUEXT_PIN_L4_TABLE` on an L4 page with `L4[0]` valid and `L4[1]` invalid, and observe `d->arch.pv.nr_l4_pages` decrementing by 1 (and going negative upon repeated calls).
- **Duplicate search:**
  - Newest upstream (`dev-qubes` `/srv/qubes-lab/repos/xen`): unfixed (`mm.c:1886,2040` in `dev-qubes`).
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
  - Tracker (`/srv/qubes-lab/tracker`): tracked from the r44 wave as `X44-0112-03` (`work/XV-012/VERIFY.md:113`).
- **Other tree (`r44`):** Identical defective logic in `r44/xen/arch/x86/mm.c` (`promote_l4_table`, `demote_l4_table`).
- **Variants:**
  - `xenidx.py similar r43:xen/arch/x86/mm.c:demote_l4_table -k 10` and `xenidx.py query --tree r43 "atomic_dec page table counter on partial promotion failure without matching atomic_inc" -k 10`: checked `demote_l[123]_table` (no domain-wide page counter), `dec_linear_uses`/`dec_linear_entries` (`mm.c:2753`, properly guarded by `type & PGT_validated` and compiled as no-ops under `CONFIG_PV_LINEAR_PT=n`).
- **Optional features/modes:**
  - `CONFIG_PV=y` (`r43/xen/.config`: enabled by Qubes; guest cannot change).
  - `VMASST_TYPE_m2p_strict` (`domain.c:1348`: set by guest or toolstack; downstream consumer only runs when `d != current->domain`).
- **Ratings:**
  - `defect: medium` — clear unbalanced atomic counter underflow, though the sole consumer (`domain.c:1348`) has limited security impact once the guest is running.
  - `trigger under Qubes defaults: high` — counter underflow itself is deterministically triggered by a 1-vCPU PV64 stub domain in one hypercall (downstream `domain.c:1348` trigger is `low`).
