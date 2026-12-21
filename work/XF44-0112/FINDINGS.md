# Findings — X44-0112 (`xen/arch/x86/mm.c:1405-2892`, tree `r44`)

## LEAD X44-0112-01 | xen/arch/x86/mm.c:2772 | Incomplete XSA-310 fix marks unvalidated PGT_partial L3/L4 page table as PGT_validated on slot-511 -EINTR

- **Path from attacker to line:**
  1. PV64 domain vCPU 0 invokes `HYPERVISOR_mmuext_op` -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3454`) -> `MMUEXT_PIN_L4_TABLE` (`mm.c:3560-3580`) or `MMUEXT_PIN_L3_TABLE` (`mm.c:3556-3580`) -> `get_page_type_preemptible()` (`mm.c:3171-3175`) -> `_get_page_type()` (`mm.c:2895-3132`) -> `validate_page()` (`mm.c:2606-2632`) -> `promote_l4_table()` (`mm.c:1755-1834`) or `promote_l3_table()` (`mm.c:1505-1635`).
  2. When slot `511` fails validation after its child table validated at least one entry (e.g., `L4[511]` points to `L3` whose slot 0 is valid and slot 1 is invalid, or `L3[511]` points to `L2` whose slot 0 is valid and slot 1 is invalid), `promote_l4_table()` (`mm.c:1795-1827`) or `promote_l3_table()` (`mm.c:1604-1632`) records `page->nr_validated_ptes = 511`, `page->partial_flags = PTF_partial_set`, and `current->arch.old_guest_table = page` (`old_guest_table_partial = true`). `validate_page()` (`mm.c:2665-2677`) leaves `page` in state `PGT_l{3,4}_page_table | PGT_partial | 1` (without `PGT_validated`, and for `L4` without ever calling `init_xen_l4_slots()` at `mm.c:1838`).
  3. `do_mmuext_op()` (`mm.c:3956-3970`) creates a continuation; on re-entry `do_mmuext_op()` (`mm.c:3462`) calls `put_old_guest_table(curr)` (`mm.c:3178-3195`) -> `_put_page_type(page, PTF_preemptible | PTF_partial_set, NULL)` (`mm.c:2786-2841`) -> `_put_final_page_type(page, x, true, NULL)` (`mm.c:2746-2783`) -> `devalidate_page(page, x, 1)` (`mm.c:2688-2730`) -> `demote_l4_table(page)` (`mm.c:1961-1999`) or `demote_l3_table(page)` (`mm.c:1914-1959`).
  4. At `i = 511` (`page->nr_validated_ptes - !(partial_flags & PTF_partial_set) = 511 - 0`), `demote_l{3,4}_table` calls `put_page_from_l{3,4}e(plNe[511], ..., PTF_partial_set)` (`mm.c:1927,1972`) -> `put_pt_page()` (`mm.c:1243-1257`) -> `_put_page_type(child, PTF_partial_set | PTF_preemptible, parent)` (`mm.c:2786-2891`).
  5. Concurrently, vCPU 1 of the same PV64 domain calls `_get_page_type(child, ...)` (e.g., `MMUEXT_PIN_L{2,3}_TABLE(child)`), winning the `cmpxchg` that clears `PGT_partial` on `child->u.inuse.type_info`. vCPU 0's `cmpxchg` at `_put_page_type` (`mm.c:2837-2839`) fails, breaks out of `switch`, hits `if ( preemptible && hypercall_preempt_check() ) return -EINTR;` (`mm.c:2889-2890`), and returns `-EINTR` to `demote_l{3,4}_table`.
  6. In `demote_l3_table` (`mm.c:1952`) and `demote_l4_table` (`mm.c:1983`), `else if ( rc == -EINTR && i < L{3,4}_PAGETABLE_ENTRIES - 1 )` evaluates to false because `i == 511`. `-EINTR` propagates unmodified to `_put_final_page_type` (`mm.c:2767-2773`), which sets `page->u.inuse.type_info |= PGT_validated;` (`mm.c:2772`).

- **What the attacker controls and what goes wrong:**
  - The PV64 guest controls the contents of `L4` (including all 16 Xen slots `L4[256..271]` prior to promotion, since `promote_l4_table` skips `!is_guest_l4_slot(d, i)` at `mm.c:1769` and only calls `init_xen_l4_slots()` after all 512 slots succeed at `mm.c:1838`), the contents of `L3`/`L2`, `vcpu_info->evtchn_upcall_pending` (making `hypercall_preempt_check()` true immediately on any retry loop at `mm.c:2889`), and the timing of a concurrent pin hypercall on vCPU 1 targeting `child`.
  - Quoted code:
    ```c
    /* xen/arch/x86/mm.c:1952-1957 (demote_l3_table; identical in demote_l4_table:1983-1988) */
    else if ( rc == -EINTR && i < L3_PAGETABLE_ENTRIES - 1 )
    {
        page->nr_validated_ptes = i + !(partial_flags & PTF_partial_set);
        page->partial_flags = partial_flags;
        rc = -ERESTART;
    }
    ```
    ```c
    /* xen/arch/x86/mm.c:2767-2773 (_put_final_page_type) */
    else if ( rc == -EINTR )
    {
        ASSERT((page->u.inuse.type_info &
                (PGT_count_mask|PGT_validated|PGT_partial)) == 1);
        smp_wmb();
        page->u.inuse.type_info |= PGT_validated;
    }
    ```
    ```c
    /* xen/arch/x86/mm.c:2836-2839, 2889-2890 (_put_page_type) */
    nx = x & ~(PGT_validated|PGT_partial);
    if ( unlikely((y = cmpxchg(&page->u.inuse.type_info,
                               x, nx)) != x) )
        break;
    ...
    if ( preemptible && hypercall_preempt_check() )
        return -EINTR;
    ```
  - Consequences:
    - **[shown]** Unvalidated `L3` or `L4` page table marked `PGT_validated`: `_put_final_page_type:2772` unconditionally sets `PGT_validated` even when the incoming `type` had `PGT_partial` (not `PGT_validated`). Even on debug builds, the `ASSERT` at `mm.c:2769-2770` passes because `_put_page_type:2836` already cleared `PGT_partial` before calling `_put_final_page_type`.
    - **[shown]** Uninitialized guest-controlled Xen L4 slots (`L4[256..271]`) and unadjusted slot 511 in a `PGT_validated` `L4`: because `promote_l4_table` exited before `init_xen_l4_slots()` (`mm.c:1838`), all 16 hypervisor PML4 slots retain arbitrary guest-written values while `L4->u.inuse.type_info == PGT_l4_page_table | PGT_validated | 1`; `_get_page_type()` (`mm.c:3020`) accepts `L4` immediately for `MMUEXT_NEW_BASEPTR` / `MMUEXT_PIN_L4_TABLE`.
    - **[shown]** Live hardware `L3` entry pointing to a guest-writable `L2` page: when triggered on `L3` with `L3[511] -> L2`, vCPU 1's concurrent `MMUEXT_PIN_L2_TABLE(L2)` fails validation (or finishes and unpins `L2`), allowing vCPU 1 to retype `L2` to `PGT_writable_page` while `L3` is marked `PGT_l3_page_table | PGT_validated | 1` and installable into a valid `L4` via `mod_l4_entry()` -> `get_page_from_l4e()`.
    - **[shown]** Release-build host `BUG_ON` crash (`mm.c:2814`): if vCPU 1 does not pin `page` and vCPU 0 simply retries `put_old_guest_table()`, `mm.c:3193` set `v->arch.old_guest_table_partial = false` on `-EINTR`; the retry calls `_put_page_type(page, PTF_preemptible, NULL)` -> `devalidate_page` (clearing `partial_flags = 0`) -> `_put_page_type(child, PTF_preemptible, parent)` without `PTF_partial_set` while `child` still has `PGT_partial`, hitting `BUG_ON((x & PGT_partial) || !((x & PGT_validated) || page_get_owner(page)->is_dying))` at `mm.c:2814`.
    - **[inferred]** Full ring-0 hypervisor memory read/write and host privilege escalation from a multi-vCPU PV64 guest by writing arbitrary leaf PTEs into the guest-writable `L2` referenced by the falsified `PGT_validated` `L3`.

- **Preconditions under Qubes defaults:**
  - Requires a PV64 domain with `>= 2` vCPUs so a second vCPU can concurrently execute `_get_page_type(child, ...)` and force `cmpxchg` contention at `mm.c:2837`.
  - Under Qubes OS 4.3/4.4 defaults: AppVMs are PVH (`qubes/vm/qubesvm.py`), HVM qubes use a PV64 Linux stub domain configured with `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), and `CONFIG_XSM` is disabled. Therefore, a default Qubes PV64 stub domain has only 1 vCPU and cannot self-contend at `mm.c:2837`. A user-configured PV64 qube (`virt_mode=pv`) inherits `vcpus = 2` by default (`qubes/vm/qubesvm.py:903`) and satisfies all preconditions, as does any multi-vCPU PV64 domain on upstream Xen.
  - Could not establish any way for dom0 or another domain to cause a `cmpxchg` failure on a 1-vCPU stub domain's `PGT_l{2,3}_page_table | PGT_partial` page during normal operation (`get_page_type(PGT_writable_page)` returns `-EINVAL` at `mm.c:2933` without attempting `cmpxchg`).

- **Decisive observation for a lab test:**
  - On a 2-vCPU PV64 domain, trigger `MMUEXT_PIN_L3_TABLE(L3)` with `L3[0..510] = 0` and `L3[511] -> L2` (where `L2[0]` is a valid L1 and `L2[1]` is invalid) while vCPU 0 has a pending event upcall and vCPU 1 repeatedly pins `L2`. Observe either: (a) a subsequent `MMUEXT_PIN_L3_TABLE(L3)` or `mod_l4_entry` referencing `L3` succeeds even though `L3[511]`'s target `L2` was never validated and is mapped writable (`PGT_writable_page`), or (b) vCPU 0's continuation hits `Xen BUG at arch/x86/mm.c:2814`.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): **unfixed** — identical code at `xen/arch/x86/mm.c:1998` (`demote_l3_table`), `2029` (`demote_l4_table`), `2775-2781` (`_put_final_page_type`), and `2840-2895` (`_put_page_type`).
  - `git log -L` / blame: commit `4e70f4476c` ("x86/mm: alloc/free_lN_table: Retain partial_flags on -EINTR", part of **XSA-310**, Oct 2019) updated the body of `else if ( rc == -EINTR && i < L{2,3,4}_PAGETABLE_ENTRIES - 1 )` to preserve `partial_flags` because `_put_page_type` can return `-EINTR` on `PGT_partial` pages, but omitted `(partial_flags & PTF_partial_set)` from the `if` condition and did not update `_put_final_page_type:2772`.
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): not reported. (`XF44-0003` reported a distinct incomplete XSA-299 fix in `arch_set_info_guest()` at `xen/arch/x86/domain.c:1509`.)

- **Comparison with `r43`:**
  - Identical vulnerable code in `r43` (Xen 4.19.6 / Qubes 4.3) at `xen/arch/x86/mm.c:1956` (`demote_l3_table`), `1987` (`demote_l4_table`), `2773` (`_put_final_page_type`), and `2838-2891` (`_put_page_type`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/mm.c:_put_final_page_type -k 10`, `xenidx.py similar r44:xen/arch/x86/mm.c:demote_l4_table -k 10`, and `xenidx.py query --tree r44 "devalidate partial page table on EINTR sets PGT_validated instead of PGT_partial" -k 12`:
    - `demote_l2_table` (`xen/arch/x86/mm.c:1904`): same missing `(partial_flags & PTF_partial_set)` check at `i == L2_PAGETABLE_ENTRIES - 1`; reachable only when `CONFIG_PV_LINEAR_PT=y` (disabled in Qubes `xen/.config`).
    - `relinquish_memory` (`xen/arch/x86/domain.c:2378-2385`, outside this chunk): same unconditional `page->u.inuse.type_info |= PGT_validated;` on `devalidate_page()` returning `-EINTR`, even when `x & PGT_partial` was set (mitigated in practice during domain destruction because all domain vCPUs are paused before `relinquish_memory` runs).
    - `validate_page` (`xen/arch/x86/mm.c:2652-2656`): symmetric `-EINTR` issue during promotion, documented as `LEAD X44-0112-02`.
    - `put_old_guest_table` (`xen/arch/x86/mm.c:3191-3194`): assumes `-EINTR` from `_put_page_type` implies the table is `PGT_validated` (`old_guest_table_partial = (rc == -ERESTART)`), amplifying `_put_final_page_type:2772` into the `mm.c:2814` `BUG_ON`.
    - `ept_invalidate_emt_range` and `p2m_pt_change_entry_type_global`: EPT/p2m helpers, no `PGT_partial` state machine. Clean.

- **Optional features / parameters:**
  - `CONFIG_PV`: enabled (`CONFIG_PV=y` in `xen/.config`); cannot be changed by guest.
  - PV64 domain with `>= 2` vCPUs: Qubes default AppVMs are PVH (`qubes/vm/qubesvm.py:237`), default HVM stubdoms are PV64 with `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`); user-configured `virt_mode=pv` qubes default to `vcpus = 2` (`qubes/vm/qubesvm.py:903`). Guest cannot change `virt_mode` or `max_vcpus`.
  - `CONFIG_PV_LINEAR_PT`: disabled (`# CONFIG_PV_LINEAR_PT is not set` in `xen/.config`); not needed for `demote_l3_table` or `demote_l4_table`, only for `demote_l2_table`.

- **Ratings:**
  - `defect: high` — Unambiguously breaks Xen's PV page-table validation invariant, allowing an unvalidated L3/L4 page table (with uninitialized Xen L4 slots or a guest-writable child L2) to be marked `PGT_validated` and hitting a release-build `BUG_ON` at `mm.c:2814`.
  - `trigger under Qubes defaults: low` — Requires a PV64 domain with at least 2 vCPUs to contest `cmpxchg` at `mm.c:2837`; Qubes defaults to PVH AppVMs and single-vCPU (`max_vcpus = 1`) PV64 stub domains, so triggering requires a user-configured `virt_mode=pv` qube or a multi-vCPU stubdom.

---

## LEAD X44-0112-02 | xen/arch/x86/mm.c:1604 | Slot-0 partial_flags omission in promote_l3_table and promote_l4_table permanently leaks general page references

- **Path from attacker to line:**
  1. Single-vCPU PV64 stub domain calls `HYPERVISOR_mmuext_op` -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3556-3580`) with `MMUEXT_PIN_L3_TABLE(L3)` (or `MMUEXT_PIN_L4_TABLE(L4)`) -> `get_page_type_preemptible()` (`mm.c:3171-3175`) -> `_get_page_type()` (`mm.c:2895-3132`) -> `validate_page()` (`mm.c:2606-2632`) -> `promote_l3_table(L3)` (`mm.c:1505-1639`) or `promote_l4_table(L4)` (`mm.c:1755-1845`).
  2. On attempt 1, `L3[0]` points to an unvalidated L2 page `L2` (containing valid L1 entries) and the stub domain arms a pending event-channel upcall before the hypercall. `promote_l3_table` at `i = 0` calls `get_page_from_l3e(L3[0], l3mfn, d, PTF_retain_ref_on_restart)` (`mm.c:1579-1580`) -> `get_page_and_type_from_mfn(L2, PGT_l2_page_table, d, PTF_preemptible | PTF_retain_ref_on_restart)` (`mm.c:1055-1114`). `get_page_from_mfn(L2, d)` increments `L2->count_info` (`mm.c:1066`).
  3. Inside `promote_l2_table(L2)` at `i = 1`, `hypercall_preempt_check()` fires (`mm.c:1430`), returning `-ERESTART`. `get_page_and_type_from_mfn` sees `retain_ref && rc == -ERESTART` (`mm.c:1107-1109`) and retains the general reference on `L2`.
  4. `promote_l3_table(L3)` (`mm.c:1582-1587`) stores `L3->nr_validated_ptes = 0` and `L3->partial_flags = PTF_partial_set`, and `validate_page(L3)` (`mm.c:2674-2677`) sets `L3->u.inuse.type_info = PGT_l3_page_table | PGT_partial | 1`.
  5. On return to the single-vCPU PV64 guest for the hypercall continuation, Xen delivers the pending event callback before executing the restarted hypercall. In its callback, the guest calls `MMUEXT_PIN_L2_TABLE(L2)`, `MMUEXT_UNPIN_TABLE(L2)`, and maps `L2` as `PGT_writable_page` (or pins `L2` as `PGT_l1_page_table`).
  6. The guest resumes `MMUEXT_PIN_L3_TABLE(L3)` (attempt 2). `_get_page_type(L3)` clears `PGT_partial` without resetting `nr_validated_ptes`/`partial_flags` (`mm.c:3125`) and enters `promote_l3_table(L3)` with `i = 0` and `partial_flags = PTF_partial_set`.
  7. `get_page_from_l3e(L3[0], l3mfn, d, PTF_partial_set | PTF_retain_ref_on_restart)` calls `get_page_and_type_from_mfn` (`mm.c:1065`), which skips `get_page_from_mfn(L2)` because `partial_set` is true. `_get_page_type(L2, PGT_l2_page_table, true)` returns `-EINVAL` (`mm.c:2957`) because `L2` now has type `PGT_writable_page` (leaving `current->arch.old_guest_table == NULL`).
  8. `get_page_and_type_from_mfn` (`mm.c:1105`) sees `partial_set == true` and does **not** call `put_page(L2)`, relying on the caller to retain `PTF_partial_set` for cleanup.
  9. Back in `promote_l3_table(L3)` (`mm.c:1600-1632`), `if ( i )` at `mm.c:1604` is false because `i == 0`. `promote_l3_table` does not set `current->arch.old_guest_table = L3` and returns `-EINVAL`. `validate_page(L3)` (`mm.c:2665-2669`) sees `L3 != current->arch.old_guest_table` (`NULL`) and sets `L3->u.inuse.type_info = 0`, permanently losing the `PTF_partial_set` ownership of `L2`'s general reference.
  10. Identical defect in `promote_l4_table(L4)` at `mm.c:1795` (`if ( i )`), and for the `-EINTR` return path at `mm.c:1588` (`else if ( rc == -EINTR && i )`) and `mm.c:1795-1800` when `_get_page_type(child)` returns `-EINTR` (`mm.c:2984,3009`), where `validate_page` (`mm.c:2652-2656`) clears `PGT_count_mask` without setting `PGT_partial` and leaks `child`'s general reference.

- **What the attacker controls and what goes wrong:**
  - A single-vCPU PV64 guest controls the contents of `L3` (or `L4`) slot `0`, the pending event-channel state that deterministically triggers `hypercall_preempt_check()` at `L2[1]`, and the type change of `L2` (or `L3`) in the event callback before resuming.
  - Quoted code:
    ```c
    /* xen/arch/x86/mm.c:1582-1607 (promote_l3_table) */
        if ( rc == -ERESTART )
        {
            page->nr_validated_ptes = i;
            /* Set 'set', leave 'general ref' set if this entry was set */
            page->partial_flags = PTF_partial_set;
        }
        else if ( rc == -EINTR && i )
        {
            page->nr_validated_ptes = i;
            page->partial_flags = partial_flags;
            rc = -ERESTART;
        }
        if ( rc < 0 )
            break;
    ...
    if ( rc < 0 && rc != -ERESTART && rc != -EINTR )
    {
        gdprintk(XENLOG_WARNING,
                 "Failure %d in promote_l3_table: slot %#x\n", rc, i);
        if ( i )
        {
            page->nr_validated_ptes = i;
            page->partial_flags = partial_flags;
    ```
    ```c
    /* xen/arch/x86/mm.c:1784-1802 (promote_l4_table) */
        if ( rc == -ERESTART )
        {
            page->nr_validated_ptes = i;
            /* Set 'set', leave 'general ref' set if this entry was set */
            page->partial_flags = PTF_partial_set;
        }
        else if ( rc < 0 )
        {
            if ( rc != -EINTR )
                gdprintk(XENLOG_WARNING,
                         "Failure %d in promote_l4_table: slot %#x\n", rc, i);
            if ( i )
            {
                page->nr_validated_ptes = i;
                page->partial_flags = partial_flags;
                if ( rc == -EINTR )
                    rc = -ERESTART;
    ```
    ```c
    /* xen/arch/x86/mm.c:1105-1111 (get_page_and_type_from_mfn) */
    if ( likely(!rc) || partial_set )
        /* nothing */;
    else if ( page == current->arch.old_guest_table ||
              (retain_ref && rc == -ERESTART) )
        ASSERT(preemptible);
    else
        put_page(page);
    ```
  - Consequences:
    - **[shown]** Permanent general page reference count leak (`count_info` incremented by +1 with no remaining owner) on `pl3e[0]` (`L2`) or `pl4e[0]` (`L3`) on every invocation, while `L3`/`L4` returns to `type_info = 0` cleanly so the guest can repeat the operation across all of its pages.
    - **[shown]** When the guest later removes leaked pages via `XENMEM_decrease_reservation` or when the domain is destroyed (`relinquish_memory`), `count_info & PGC_count_mask` never reaches `0`, so `free_domheap_page()` is never called: the pages remain permanently allocated in Xen and the destroyed domain persists as a zombie domain (holding its leaked RAM and domain structure until host reboot).
    - **[shown]** Works deterministically on a single-vCPU (`max_vcpus = 1`) PV64 stub domain with zero race condition.
    - **[inferred]** Repeated restarts of an HVM qube with a compromised PV64 stub domain permanently exhaust host RAM (each stubdom leaks its ~128-160 MiB RAM allocation) and accumulate zombie domains in Xen.

- **Preconditions under Qubes defaults:**
  - Requires only a PV64 domain with `>= 1` vCPU — satisfied directly by every HVM qube's default PV64 Linux stub domain (`sys-net`, `sys-usb`, Windows/HVM qubes; `tools/libs/light/libxl_dm.c:2082-2085`).
  - No special XSM policy, Kconfig option, or multi-vCPU configuration required (`CONFIG_PV=y`, `CONFIG_PV_LINEAR_PT=n`, `CONFIG_XSM=n`).
  - Nothing left unestablished for the single-vCPU `-EINVAL` path.

- **Decisive observation for a lab test:**
  - Inside a 1-vCPU PV64 stub domain, run the sequence above on a target page `L2` (pin `L3` with `L3[0] -> L2` while preempting `L2` at slot 1 via a pending event channel; in the event handler pin/unpin `L2` and map `L2` writable; resume pinning `L3` which returns `-EINVAL`), then unmap `L2` and issue `XENMEM_decrease_reservation` on `L2` or destroy the stub domain. Observe via Xen debug key `q` / `xl list` that the domain's `tot_pages` stays non-zero after destruction (zombie domain with permanently leaked `L2` page).

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): **unfixed** — identical `if ( i )` checks at `xen/arch/x86/mm.c:1634,1650` (`promote_l3_table`) and `1841` (`promote_l4_table`).
  - `git log -L` / blame: introduced by XSA-299 (`18b0ab6978`, "x86/mm: Always retain a general ref on partial", Oct 2019), which started retaining a general reference whenever `PTF_partial_set` is set (including at `i == 0`), and missed by XSA-299 (`3c15a2d8cc`) and XSA-310 (`4e70f4476c`), which preserved `partial_flags` inside `if ( i )` without widening the guard to `if ( i || partial_flags )`.
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): not reported.

- **Comparison with `r43`:**
  - Identical vulnerable code in `r43` (Xen 4.19.6 / Qubes 4.3) at `xen/arch/x86/mm.c:1592,1608` (`promote_l3_table`), `1799` (`promote_l4_table`), and `2655-2670` (`validate_page`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/mm.c:promote_l3_table -k 10` and `xenidx.py query --tree r44 "partial page table promotion error at slot zero skips old_guest_table cleanup and leaks general reference" -k 12`:
    - `promote_l2_table` (`xen/arch/x86/mm.c:1458,1469`): exact same `if ( i )` instead of `if ( i || partial_flags )` omission; reachable only if `CONFIG_PV_LINEAR_PT=y` (because without linear page tables `demote_l2_table` never sets `PTF_partial_set` on an L2; `CONFIG_PV_LINEAR_PT` is disabled in Qubes).
    - `promote_l1_table` (`xen/arch/x86/mm.c:1317-1366`): non-preemptible and cleans up `while ( i-- > 0 )` directly on failure; does not use `partial_flags`. Clean.
    - `demote_l{2,3,4}_table` (`xen/arch/x86/mm.c:1904,1952,1983`): symmetric boundary bug at `i == 511` documented in `LEAD X44-0112-01`.
    - `put_old_guest_table` (`mm.c:3178-3215`) and `vcpu_destroy_pagetables` (`mm.c:3217-3292`): do not drop `PTF_partial_set` on slot-0 promotion errors; clean for this pattern.

- **Optional features / parameters:**
  - `CONFIG_PV`: enabled (`CONFIG_PV=y` in `xen/.config`); cannot be changed by guest.
  - PV64 stub domain for HVM qubes: enabled by default in Qubes OS (`qubes/vm/qubesvm.py` + `tools/libs/light/libxl_dm.c:2082-2085`, `LIBXL_DOMAIN_TYPE_PV`, `max_vcpus = 1`); guest cannot change domain type.
  - `CONFIG_PV_LINEAR_PT`: disabled (`# CONFIG_PV_LINEAR_PT is not set`); not needed for `promote_l3_table` or `promote_l4_table`, only for `promote_l2_table`.

- **Ratings:**
  - `defect: high` — Unconditional, repeatable permanent page reference leak in Xen's core PV page-table validation state machine (incomplete XSA-299/XSA-310 fix), causing permanent host RAM exhaustion and zombie domains.
  - `trigger under Qubes defaults: high` — Deterministically triggerable with zero timing race by any compromised 1-vCPU PV64 stub domain (`sys-net`, `sys-usb`, or any HVM qube stubdom) under Qubes OS 4.3 and 4.4 defaults.

---

## LEAD X44-0112-03 | xen/arch/x86/mm.c:1994 | demote_l4_table unconditionally decrements d->arch.pv.nr_l4_pages on partial L4 demotion

- **Path from attacker to line:**
  1. PV64 domain calls `HYPERVISOR_mmuext_op` (`MMUEXT_PIN_L4_TABLE(L4)`) -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3560-3580`) -> `get_page_type_preemptible()` -> `_get_page_type()` (`mm.c:3132`) -> `validate_page()` (`mm.c:2632`) -> `promote_l4_table(L4)` (`mm.c:1755-1845`).
  2. `L4[0]` points to a valid L3 page and `L4[1]` contains invalid flags (`rc = -EINVAL`). `promote_l4_table` sets `L4->nr_validated_ptes = 1`, `current->arch.old_guest_table = L4`, `old_guest_table_partial = true` (`mm.c:1795-1827`), breaks out with `rc = -EINVAL`, and skips `if ( !rc ) { ... atomic_inc(&d->arch.pv.nr_l4_pages); }` (`mm.c:1836-1841`).
  3. `validate_page(L4)` (`mm.c:2665-2677`) sets `PGT_partial` on `L4`.
  4. On continuation, `do_mmuext_op()` (`mm.c:3462`) calls `put_old_guest_table(curr)` (`mm.c:3185`) -> `_put_page_type(L4, PTF_preemptible | PTF_partial_set, NULL)` (`mm.c:2841`) -> `_put_final_page_type(L4, ...)` (`mm.c:2749`) -> `devalidate_page(L4, ...)` (`mm.c:2729`) -> `demote_l4_table(L4)` (`mm.c:1961-1999`).
  5. `demote_l4_table(L4)` demotes slot 0 (`i = 0`), completes with `rc >= 0`, and unconditionally executes `atomic_dec(&d->arch.pv.nr_l4_pages);` (`mm.c:1992-1996`).

- **What the attacker controls and what goes wrong:**
  - Any PV64 domain (even with 1 vCPU) can repeatedly submit a failing `MMUEXT_PIN_L4_TABLE(L4)` with valid `L4[0]` and invalid `L4[1]`. Every failed pin executes `atomic_dec(&d->arch.pv.nr_l4_pages)` without a matching `atomic_inc`.
  - Quoted code:
    ```c
    /* xen/arch/x86/mm.c:1836-1841 (promote_l4_table) */
    if ( !rc )
    {
        init_xen_l4_slots(pl4e, l4mfn,
                          d, INVALID_MFN, VM_ASSIST(d, m2p_strict));
        atomic_inc(&d->arch.pv.nr_l4_pages);
    }
    ```
    ```c
    /* xen/arch/x86/mm.c:1992-1996 (demote_l4_table) */
    if ( rc >= 0 )
    {
        atomic_dec(&d->arch.pv.nr_l4_pages);
        rc = 0;
    }
    ```
  - Consequences:
    - **[shown]** `d->arch.pv.nr_l4_pages` is decremented below the true number of validated L4 pages and underflows to negative values (or wraps to `0` while validated L4 pages exist).
    - **[shown]** `d->arch.pv.nr_l4_pages` is read in `arch_set_info_guest()` (`xen/arch/x86/domain.c:1440-1472`) during PV64 restore with `VMASST_TYPE_m2p_strict`: if `nr_l4_pages` is non-zero (e.g., `-1`) while `d->page_list` has no `PGT_l4_page_table` pages, the `for ( i = 0; ; )` loop never sets `done = true` and loops indefinitely returning `-ERESTART`; if `nr_l4_pages` is `0` while L4 pages exist, `fill_ro_mpt()` is skipped.
    - **[shown]** Under Qubes OS runtime, `arch_set_info_guest()` only enters this block when `v->vcpu_id == 0 && !v->is_initialised && d != current->domain` (`domain.c:1430-1443`), so an already-running PV64 stub domain cannot cause `arch_set_info_guest()` to read its underflowed counter.

- **Preconditions under Qubes defaults:**
  - Underflowing `d->arch.pv.nr_l4_pages` requires only a 1-vCPU PV64 domain (e.g., any Qubes PV64 stub domain).
  - Observing downstream impact via `arch_set_info_guest()` (`domain.c:1443`) additionally requires a toolstack restoring a PV64 domain (`XEN_DOMCTL_setvcpucontext` on uninitialized vCPU 0 with `VMASST_TYPE_m2p_strict` newly enabled) after a failed partial L4 pin on that domain, which does not occur under Qubes OS defaults (Qubes does not perform live migration/restore of untrusted PV64 checkpoints).

- **Decisive observation for a lab test:**
  - Inside a PV64 domain, issue `MMUEXT_PIN_L4_TABLE` on a page with valid `L4[0]` and invalid `L4[1]` (which returns `-EINVAL`), and inspect `d->arch.pv.nr_l4_pages` before and after: it decreases by 1 per failed call despite no L4 table being promoted, underflowing past 0.

- **Duplicate search:**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): **unfixed** — identical `atomic_dec(&d->arch.pv.nr_l4_pages)` at `xen/arch/x86/mm.c:2040`.
  - `git log -S nr_l4_pages`: introduced in `be05b5385f` ("x86/PV: fix unintended dependency of m2p-strict mode on migration-v2"); never updated to distinguish `PGT_validated` vs `PGT_partial` in `demote_l4_table` (note `devalidate_page` passes only `page`, not `type`, to `demote_l4_table`).
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): not reported.

- **Comparison with `r43`:**
  - Identical code in `r43` (Xen 4.19.6 / Qubes 4.3) at `xen/arch/x86/mm.c:1844` (`promote_l4_table`) and `1998` (`demote_l4_table`).

- **Variants:**
  - `xenidx.py query --tree r44 "atomic_dec page table counter on demote without checking full promotion" -k 12`:
    - `dec_linear_uses` / `dec_linear_entries` (`mm.c:621,645,750,755`): guarded in `_put_final_page_type` (`mm.c:2751-2752`) by `(type & PGT_validated) && rc != -EINTR`, proving Xen already uses `type & PGT_validated` at `_put_final_page_type` for exactly this distinction.
    - No other per-domain page-table count is decremented in `demote_l{1,2,3}_table`.

- **Optional features / parameters:**
  - `CONFIG_PV`: enabled (`CONFIG_PV=y` in `xen/.config`); guest cannot change.
  - PV64 domain restore with `VMASST_TYPE_m2p_strict`: Qubes OS does not migrate/restore PV64 domains; `nr_l4_pages` is only consulted before `vcpu[0]->is_initialised` is set.

- **Ratings:**
  - `defect: medium` — Clear accounting bug (`atomic_dec` without matching `atomic_inc` on partial L4 demotion), causing `nr_l4_pages` underflow and a potential restore-path infinite `-ERESTART` loop if triggered before vCPU 0 initialization.
  - `trigger under Qubes defaults: low` — Although any 1-vCPU PV64 stub domain can underflow `nr_l4_pages`, its sole reader (`arch_set_info_guest`, `domain.c:1443`) is unreachable after vCPU 0 is initialized under Qubes defaults.

---

## LEAD X44-0112-04 | xen/arch/x86/mm.c:2255 | mod_l1_entry and demote_l1_table drop foreign PV PGT_writable_page ref without flushing local TLB

- **Path from attacker to line:**
  - **Path A (`mod_l1_entry`, `mm.c:2255`):**
    1. Two colluding PV64 stub domains `S1` and `S2` (each with `max_vcpus = 1`) run on distinct pCPUs `C1` and `C2`. `S1` grants a RAM page `P` (owned by `S1`, `!paging_mode_external(S1)`) to `S2`.
    2. `S2` maps `P` writable via `HYPERVISOR_grant_table_op(GNTTABOP_map_grant_ref)` with `GNTMAP_host_map` (and without `GNTMAP_readonly` or `GNTMAP_device_map`). `map_grant_ref()` (`xen/common/grant_table.c:1215-1225`) takes **one** `PGT_writable_page` type reference (`typecnt = 1`) and calls `create_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:37-126`), which installs the writable L1 PTE in `S2`'s L1 table without taking a second type reference.
    3. `S2` touches the mapped virtual address `VA` on `C2`, caching a writable TLB entry `(VA -> P, RW)`.
    4. `S2` overwrites that L1 PTE with `0` via `HYPERVISOR_mmu_update(MMU_NORMAL_PT_UPDATE)` -> `do_mmu_update()` (`mm.c:4142`) -> `mod_l1_entry()` (`mm.c:2152-2257`), OR via `HYPERVISOR_update_va_mapping(va, 0, UVMF_NONE)` -> `__do_update_va_mapping()` (`mm.c:4508`) -> `mod_l1_entry()`.
    5. `mod_l1_entry()` writes `0` to `pl1e` (`mm.c:2249`) and calls `put_page_from_l1e(ol1e, pt_dom=S2)` (`mm.c:2255`) -> `put_page_and_type(P)` (`mm.c:1235-1237`) -> `_put_page_type(P)` (`mm.c:2823-2873`), dropping `P`'s `PGT_writable_page` count from `1` to `0` and recording only `P->tlbflush_timestamp` (`mm.c:2857`), with **no TLB flush of `S2->dirty_cpumask`** (`do_mmu_update` does not set `flush_linear_pt` for `PGT_l1_page_table` at `mm.c:4141-4144`, and `__do_update_va_mapping` does not flush when `flags == UVMF_NONE` at `mm.c:4525`).
  - **Path B (`demote_l1_table`, `mm.c:1856`):**
    1. Same setup, with the writable grant PTE placed in an L1 table reachable via `S2`'s user L4 (`guest_table_user`).
    2. `S2` switches `guest_table_user` to `0` via `HYPERVISOR_mmuext_op(MMUEXT_NEW_USER_BASEPTR)` -> `do_mmuext_op()` (`mm.c:3728-3735`) -> `put_page_and_type_preemptible(old_user_l4)` -> `demote_l4_table` -> `demote_l3_table` -> `demote_l2_table` -> `demote_l1_table` (`mm.c:1847-1859`).
    3. `MMUEXT_NEW_USER_BASEPTR` performs no TLB flush before tearing down `old_user_l4`, so `demote_l1_table()` calls `put_page_from_l1e(pl1e[i], S2)` (`mm.c:1856`), dropping `P`'s `PGT_writable_page` count to `0` without flushing `S2->dirty_cpumask`.
  - **Promotion on `S1`:**
    - `S1` immediately calls `MMUEXT_PIN_L1_TABLE(P)` -> `_get_page_type(P, PGT_l1_page_table, true)` (`mm.c:3037-3069`). Line `3050` copies only `page_get_owner(P)->dirty_cpumask` (`S1->dirty_cpumask`), which does not include `C2` (running `S2`). `C2` receives no TLB flush IPI.

- **What the attacker controls and what goes wrong:**
  - `S1` controls granting `P` to `S2` and retyping `P` to `PGT_l1_page_table` (note `_get_page_type` checks only `P->u.inuse.type_info` count == 0, not grant `act->pin`). `S2` controls unmapping the foreign grant PTE via `mod_l1_entry` or `demote_l1_table` with no TLB flush and writing through the stale writable TLB entry on `C2`.
  - Quoted code:
    ```c
    /* xen/arch/x86/mm.c:2249-2256 (mod_l1_entry) */
        else if ( unlikely(!UPDATE_ENTRY(l1, pl1e, ol1e, nl1e, gl1mfn, pt_vcpu,
                                         preserve_ad)) )
        {
            return -EBUSY;
        }

        put_page_from_l1e(ol1e, pt_dom);
        return rc;
    ```
    ```c
    /* xen/arch/x86/mm.c:1847-1859 (demote_l1_table) */
    static void demote_l1_table(struct page_info *page)
    {
        struct domain *d = page_get_owner(page);
        l1_pgentry_t *pl1e;
        unsigned int  i;

        pl1e = __map_domain_page(page);

        for ( i = 0; i < L1_PAGETABLE_ENTRIES; i++ )
            put_page_from_l1e(pl1e[i], d);

        unmap_domain_page(pl1e);
    }
    ```
    ```c
    /* xen/arch/x86/mm.c:3047-3056 (_get_page_type, caller context) */
    cpumask_t *mask = this_cpu(scratch_cpumask);

    BUG_ON(in_irq());
    cpumask_copy(mask, d->dirty_cpumask);

    /* Don't flush if the timestamp is old enough */
    tlbflush_filter(mask, page->tlbflush_timestamp);

    if ( unlikely(!cpumask_empty(mask)) )
        flush_mask(mask, ...);
    ```
  - Consequences:
    - **[shown]** `P`'s `PGT_writable_page` type count drops to `0` while `S2` on pCPU `C2` still holds a live hardware writable TLB entry for `P` (surviving hypercall return on AMD CPUs and Intel `RDCL_NO` CPUs where XPTI is off, and on Intel XPTI CPUs where default `opt_pcid = PCID_XPTI` uses `X86_CR3_NOFLUSH`).
    - **[shown]** `S1` promotes `P` to `PGT_l1_page_table | PGT_validated` without flushing `C2` (`mm.c:3050` flushes only `S1->dirty_cpumask`).
    - **[inferred]** `S2` writes arbitrary validated-bypassing L1 PTEs into `P` via its stale writable TLB entry while `S1` uses `P` as a live hardware L1 page table, achieving arbitrary physical memory read/write and host privilege escalation.

- **Preconditions under Qubes defaults:**
  - Requires two colluding compromised PV64 stub domains (`S1`, `S2`) running concurrently (e.g., stub domains of two HVM qubes such as `sys-net` and `sys-usb`). Both work with Qubes's default `max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`).
  - `CONFIG_XSM` is disabled (`# CONFIG_XSM is not set`), so Xen's dummy XSM policy permits grant mappings between any two domains without dom0 involvement.
  - Note: a single stub domain mapping a grant from an honest `dom0` cannot trigger `dom0` to immediately retype `P` while `act->pin` remains non-zero, because honest Linux checks grant release before freeing; thus two colluding PV64 domains are required.
  - Note: in release builds (`!CONFIG_DEBUG`), `_PAGE_GNTTAB` is `0` (`xen/arch/x86/include/asm/page.h:337-340`), so `put_page_from_l1e` (`mm.c:1220-1228`) does not even inject `#GP` on implicit unmap of a grant PTE.

- **Decisive observation for a lab test:**
  - Run two 1-vCPU PV64 stub domains `S1` and `S2` on two pCPUs. Have `S1` grant page `P` writable to `S2`, `S2` map `P` via `GNTTABOP_map_grant_ref(GNTMAP_host_map)`, touch `VA`, clear the L1 PTE via `HYPERVISOR_update_va_mapping(VA, 0, UVMF_NONE)` (or `HYPERVISOR_mmu_update`), and have `S1` immediately pin `P` via `MMUEXT_PIN_L1_TABLE(P)`. Observe `MMUEXT_PIN_L1_TABLE(P)` succeeds (`rc == 0`) while `S2` can still write to `VA` without faulting and the written bytes appear inside `S1`'s pinned L1 page table `P`.

- **Duplicate search:**
  - **In-chunk companion sites of `LEAD X44-0094-01`:** `/srv/qubes-lab/tracker/work/XF44-0094/FINDINGS.md` reported the same cross-domain PV writable-TLB defect for `create_grant_pv_mapping()` (`xen/arch/x86/pv/grant_table.c:122`) and `replace_grant_pv_mapping()` (`pv/grant_table.c:320`) and explicitly noted `mod_l1_entry:2255` and `demote_l1_table:1856` as out-of-chunk variants. Recorded here because both sites reside in chunk `X44-0112`, and patching only `pv/grant_table.c` would leave `mod_l1_entry` and `demote_l1_table` vulnerable (a complete fix must flush `l1e_owner->dirty_cpumask` on foreign writable `put_page_from_l1e` drops or track foreign dirty CPUs before `_get_page_type` retypes the page).
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, Xen 4.23-unstable): **unfixed** — `mod_l1_entry` (`xen/arch/x86/mm.c:2286`) and `demote_l1_table` (`xen/arch/x86/mm.c:1895`) still call `put_page_from_l1e` with no TLB flush of `pt_dom`/`d`.
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`.

- **Comparison with `r43`:**
  - Identical code in `r43` (Xen 4.19.6 / Qubes 4.3) at `xen/arch/x86/mm.c:2258` (`mod_l1_entry`) and `1860` (`demote_l1_table`).

- **Variants:**
  - `xenidx.py similar r44:xen/arch/x86/mm.c:mod_l1_entry -k 10`, `xenidx.py similar r44:xen/arch/x86/mm.c:demote_l1_table -k 10`, and `xenidx.py query --tree r44 "put_page_from_l1e drops foreign writable page type without flushing TLB" -k 12`:
    - `create_grant_pv_mapping` (`xen/arch/x86/pv/grant_table.c:122`) and `replace_grant_pv_mapping` (`pv/grant_table.c:320`): already reported in `XF44-0094`.
    - `ptwr_emulated_update` (`xen/arch/x86/pv/ro-page-fault.c:212`, outside this chunk): also calls `put_page_from_l1e(ol1e, d)` without flushing `d->dirty_cpumask` (also noted by `XF44-0094`).
    - `promote_l1_table` (`xen/arch/x86/mm.c:1362`): calls `put_page_from_l1e` only on rollback of an unvalidated L1 table that was never active in hardware TLBs. Clean.
    - `mod_l{2,3,4}_entry` (`mm.c:2319,2382,2444`): `do_mmu_update` sets `pg_owner == pt_owner` (`mm.c:4147,4156,4165`) and `flush_linear_pt = true` (`mm.c:4152,4161,4170`), flushing `pt_owner->dirty_cpumask` at `mm.c:4316-4345`. Clean.

- **Optional features / parameters:**
  - `CONFIG_PV=y`, `CONFIG_GRANT_TABLE=y`, `CONFIG_XSM=n` (all Qubes defaults in `xen/.config`); guest cannot change.
  - XPTI / PCID: XPTI is off by default on AMD and Intel `RDCL_NO` CPUs; when XPTI is on, Xen defaults to `opt_pcid = PCID_XPTI` (`X86_CR3_NOFLUSH`), preserving guest TLB entries across hypercall return (see `XF44-0094`). Guest cannot change.
  - Multiple running HVM qubes with PV64 stub domains (`sys-net`, `sys-usb`, etc.): standard Qubes OS default configuration.

- **Ratings:**
  - `defect: high` — Cross-domain stale writable TLB entry across PV page-table retyping, bypassing Xen's PV page-table validation invariant.
  - `trigger under Qubes defaults: medium` — Requires two colluding compromised 1-vCPU PV64 stub domains running concurrently (no special config, XSM off by default; matches `X44-0094-01`'s rating).
