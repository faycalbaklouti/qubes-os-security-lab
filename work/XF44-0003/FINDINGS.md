# Findings: X44-0003 (`xen/arch/x86/domain.c:1111-2440`)

## LEAD X44-0003-01 | xen/arch/x86/domain.c:1509 | PV64 arch_set_info_guest reuses partially-demoted old_guest_table as active CR3

### Path from attacker to the line
1. PV64 guest invokes `__HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, arg)` -> `do_vcpu_op()` (`xen/arch/x86/domain.c:1672, 1754`).
2. `common_vcpu_op()` (`xen/common/domain.c:2159-2166`) checks `v->vcpu_info_area.map != &dummy_vcpu_info` and calls `arch_initialise_vcpu(v, arg)` (`xen/arch/x86/domain.c:1625`). On `-ERESTART`, it creates a continuation `hypercall_create_continuation(__HYPERVISOR_vcpu_op, "iih", cmd, vcpuid, arg)`.
3. `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1642`) calls `default_initialise_vcpu(v, arg)` (`xen/common/domain.c:1991`), which re-copies `struct vcpu_guest_context` from guest memory (`copy_from_guest(ctxt, arg, 1)` at line 2000), takes `domain_lock(d)`, checks `!v->is_initialised`, and calls `arch_set_info_guest(v, ctxt)` (`xen/common/domain.c:2007`).
4. `arch_set_info_guest()` (`xen/arch/x86/domain.c:1122-1623`) validates `c.nat->ctrlreg[3]` and `c.nat->ctrlreg[1]` at lines `1504-1583`.

### What the attacker controls and what goes wrong
The PV64 guest controls the contents of the `struct vcpu_guest_context` at guest pointer `arg` (in particular `ctrlreg[3]` and `ctrlreg[1]`), and if another vCPU of the domain (or a peer sharing the `arg` page / DMA) can modify `*arg` between hypercall continuations, each continuation re-reads `*arg` via `copy_from_guest()` (`xen/common/domain.c:2000`).

In `xen/arch/x86/domain.c:1504-1575`:
```c
    cr3_mfn = _mfn(xen_cr3_to_pfn(c.nat->ctrlreg[3]));
    cr3_page = get_page_from_mfn(cr3_mfn, d);

    if ( !cr3_page )
        rc = -EINVAL;
    else if ( cr3_page == v->arch.old_guest_table )
    {
        v->arch.old_guest_table = NULL;
        put_page(cr3_page);
    }
    else
    {
        if ( !compat )
            rc = put_old_guest_table(v);
        if ( !rc )
            rc = get_page_type_preemptible(cr3_page,
                                           !compat ? PGT_root_page_table
                                                   : PGT_l3_page_table);
...
    }
    if ( rc )
        /* handled below */;
    else if ( !compat )
    {
        v->arch.guest_table = pagetable_from_page(cr3_page);
        if ( c.nat->ctrlreg[1] )
        {
            ...
                rc = get_page_type_preemptible(cr3_page, PGT_root_page_table);
                switch ( rc )
                {
                case -EINTR:
                    rc = -ERESTART;
                    /* Fallthrough */
                case -ERESTART:
                    /*
                     * NB that we're putting the kernel-mode table
                     * here, which we've already successfully
                     * validated above; hence partial = false;
                     */
                    v->arch.old_guest_ptpg = NULL;
                    v->arch.old_guest_table =
                        pagetable_get_page(v->arch.guest_table);
                    v->arch.old_guest_table_partial = false;
                    v->arch.guest_table = pagetable_null();
                    break;
```

The missing check is at line 1509: `else if ( cr3_page == v->arch.old_guest_table )` does not check `!v->arch.old_guest_table_partial`.

State progression:
1. Attempt 1: guest supplies a valid L4 page `P1` in `ctrlreg[3]` (with many L3/L2/L1 children and its only type ref from this call) and a large unvalidated L4 page `P2` in `ctrlreg[1]` that preempts (`-ERESTART`) inside `get_page_type_preemptible(P2, PGT_root_page_table)`. Lines `1565-1569` save `v->arch.old_guest_table = P1`, `v->arch.old_guest_table_partial = false`, `v->arch.guest_table = pagetable_null()`, and return `-ERESTART`.
2. Attempt 2 (continuation): a concurrent writer changes `arg->ctrlreg[3]` to a different MFN `P3 != P1`. Line 1509 is false, so line 1517 calls `put_old_guest_table(v)` (`xen/arch/x86/mm.c:3178-3195`), which calls `_put_page_type(P1, PTF_preemptible, NULL)` -> `_put_final_page_type()` -> `devalidate_page()` -> `demote_l4_table(P1)` (`xen/arch/x86/mm.c:1961-1999`). `demote_l4_table(P1)` walks down from slot 511 dropping child L3/L2/L1 type and general references via `put_page_from_l4e(pl4e[i], ...)` without zeroing `pl4e[i]`. When preempted (`-ERESTART`), `_put_final_page_type()` (`xen/arch/x86/mm.c:2778-2779`) leaves `P1->u.inuse.type_info` with `PGT_partial` set and `PGT_validated` clear, and `put_old_guest_table(v)` (`xen/arch/x86/mm.c:3193`) sets `v->arch.old_guest_table_partial = true` while keeping `v->arch.old_guest_table = P1`.
3. Attempt 3 (continuation, or a fresh `VCPUOP_initialise` call after causing a continuation to exit with `-EINVAL`): the concurrent writer changes `arg->ctrlreg[3]` back to `P1` and `arg->ctrlreg[1]` to `0`. Line 1509 matches `cr3_page == v->arch.old_guest_table` without checking `v->arch.old_guest_table_partial`, clears `v->arch.old_guest_table = NULL`, drops the temporary ref from line 1505, leaves `rc = 0`, assigns `v->arch.guest_table = pagetable_from_page(P1)` at line 1543, sets `v->is_initialised = 1` at line 1608, and calls `update_cr3(v)` (`xen/arch/x86/mm.c:559-574`), which installs `P1`'s MFN directly into `v->arch.cr3` with no validation check.

### Consequences
- **[shown] Host hypervisor crash (`BUG_ON`) on release builds**: when `v` later switches CR3 (`new_guest_cr3()` at `xen/arch/x86/mm.c:3390`) or the domain is destroyed (`vcpu_destroy_pagetables()` at `xen/arch/x86/mm.c:3256`), Xen calls `put_page_and_type_preemptible(P1)` -> `_put_page_type(P1, PTF_preemptible, NULL)` without `PTF_partial_set`. Line 2814 of `xen/arch/x86/mm.c` executes `BUG_ON((x & PGT_partial) || !((x & PGT_validated) || page_get_owner(page)->is_dying));`, which crashes the host because `P1` has `PGT_partial` set (even when `d->is_dying` is true).
- **[shown] Unvalidated, partially-demoted L4 page table active in hardware CR3**: `demote_l4_table(P1)` (`xen/arch/x86/mm.c:1970-1976`) drops type and general references on upper guest L4 slots' L3/L2/L1 children (starting from slot 511 downwards) without clearing the L4Es in `P1`, while preserving Xen's L4 slots (`is_guest_l4_slot` check). Once `P1` is installed as `v->arch.guest_table` and `v->arch.cr3`, those already-demoted L3/L2/L1 pages have type count 0 and can be retyped to `PGT_writable_page` while `P1` still references them as live hardware page-table entries.
- **[inferred] Guest-to-hypervisor / cross-domain memory read/write breakout**: because another vCPU of the PV64 guest can map the demoted L3/L2/L1 page as writable while `v` executes with hardware `CR3 = P1`, modifying entries in that page lets `v` map arbitrary host physical MFNs (Xen, dom0, or other domains) through the hardware MMU.
- **[shown] General refcount leak on `P1`**: `_put_final_page_type` (`xen/arch/x86/mm.c:2778`) took an extra `get_page_light(P1)` reference associated with `PGT_partial`, which is never released when line 1511 clears `v->arch.old_guest_table` without consuming `PGT_partial`.

### Preconditions under Qubes defaults
- Requires a **PV64 domain** (`CONFIG_PV=y` in Qubes `xen/.config`) with an uninitialised vCPU (`max_vcpus >= 2`, `v->is_initialised == 0`), plus a concurrent modifier of the `arg` buffer during hypercall continuation (a 3rd vCPU `max_vcpus >= 3`, or a cooperating domain writing a grant/foreign-mapped page used as `arg`, or DMA from a passthrough device).
- Under Qubes OS defaults: AppVMs default to PVH (`qubes-core-admin/qubes/vm/qubesvm.py:268`), PCI driver domains default to HVM (`qubesvm.py:262-263`), and PV64 stub domains are created with `dm_config->b_info.max_vcpus = 1` (`tools/libs/light/libxl_dm.c:2085`), so vCPU 0 is already initialised by the toolstack and no uninitialised vCPU exists in default Qubes domains.
- Reachable in Qubes if a user explicitly configures a qube with `virt_mode=pv` and `vcpus >= 3` (or `vcpus >= 2` with shared memory/DMA modifying `arg`). Not established: whether any optional Qubes component or custom stubdom config increases stubdomain `max_vcpus` above 1.

### Decisive observation for a lab test
In a PV64 domain with 3 vCPUs (vCPU 0 and vCPU 2 online, vCPU 1 uninitialised), have vCPU 0 call `VCPUOP_initialise(1, arg)` with large L4 tables in `ctrlreg[3]=P1` and `ctrlreg[1]=P2` while vCPU 2 toggles `arg->ctrlreg[3]` to `P3` once `P1` is saved and then back to `P1` (with `ctrlreg[1]=0`) after `put_old_guest_table(v1)` preempts. Observe: (1) `VCPUOP_initialise(1)` returns `0` while `P1->u.inuse.type_info` still has `PGT_partial` set and `PGT_validated` clear; (2) destroying the domain (or switching CR3 on vCPU 1) triggers `Xen BUG at arch/x86/mm.c:2814` in `_put_page_type`.

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` 4.23-unstable, `HEAD` `6d59811c3e`): `git log -L 1500,1605:xen/arch/x86/domain.c` shows lines 1514-1518 are unchanged (`else if ( cr3_page == v->arch.old_guest_table )` still lacks `!v->arch.old_guest_table_partial`). Commit `99d2b14991` ("x86: make arch_set_info_guest() preemptible") introduced the reuse branch, and XSA-299 commit `c40b33d726` added `old_guest_table_partial` without updating line 1509.
- `xsa-history.tsv`: XSA-299 touched `arch_set_info_guest` (`c40b33d726`), leaving this incomplete-fix gap; no subsequent XSA fixes it.
- Tracker `/srv/qubes-lab/tracker`: grep for `old_guest_table`, `old_guest_table_partial`, and `arch_set_info_guest` returned zero advisories, findings, or proofs covering this defect.

### Comparison with r43
- `r43` (`xen/arch/x86/domain.c:1414-1418`, Xen 4.19.6-9) has the exact same code and the exact same defect.

### Variants checked (`xenidx.py`)
- Ran `xenidx.py similar r44:xen/arch/x86/domain.c:arch_set_info_guest -k 12` and `xenidx.py query --tree r44 "reuse old_guest_table or partial page table on continuation without checking old_guest_table_partial" -k 12`, plus full-tree grep of `old_guest_table`:
  - `xen/arch/x86/mm.c:put_old_guest_table` (3178-3215): passes `PTF_partial_set` based on `v->arch.old_guest_table_partial`; safe.
  - `xen/arch/x86/mm.c:new_guest_cr3` (3295-3406): calls `put_old_guest_table(curr)` unconditionally before checking `old_base_mfn == mfn` (`guest_table`, never `old_guest_table`); safe.
  - `xen/arch/x86/mm.c:do_mmuext_op` (`MMUEXT_NEW_USER_BASEPTR`, 3690-3745): calls `put_old_guest_table(curr)` at top of `do_mmuext_op` (`3462`), checks `old_mfn == op.arg1.mfn` against `guest_table_user` (never `old_guest_table`); safe.
  - `xen/arch/x86/mm.c:vcpu_destroy_pagetables` (3217-3292): calls `put_old_guest_table(v)` first, never reuses `old_guest_table`; safe.
  - `xen/arch/x86/hvm/domain.c:arch_set_info_hvm_guest` (103-325): HVM-only, no `old_guest_table`; safe.
  - No other site in `r44` reuses `old_guest_table` as an active page table.

### Optional features / modes / parameters
- `virt_mode=pv` (PV64 domain): Qubes default is `pvh` for AppVMs and `hvm` for PCI driver domains (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`), `pv` is user-configured in dom0; guest cannot change it.
- Stubdomain `max_vcpus`: hardcoded to `1` in `tools/libs/light/libxl_dm.c:2085`; guest/stubdom cannot change it.
- `vcpus` for user PV64 qubes: Qubes default is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`), user-configurable in dom0; guest cannot change it.
- `CONFIG_PV=y`: enabled in Qubes `xen/.config`.

### Ratings
- `defect: high` — missing `!v->arch.old_guest_table_partial` check directly violates XSA-299's core page-table validation invariant, causing both a release-build host `BUG_ON` crash and installation of a partially-demoted L4 table with dangling live PTEs into hardware `CR3`.
- `trigger under Qubes defaults: low` — default Qubes AppVMs are PVH, driver domains are HVM, and PV64 stub domains have `max_vcpus = 1`; triggering requires a non-default multi-vCPU PV64 qube (`virt_mode=pv`, `vcpus >= 3` or `vcpus >= 2` with shared memory/DMA).

---

## LEAD X44-0003-02 | xen/arch/x86/domain.c:1543 | PV64 arch_set_info_guest leaks v->arch.guest_table refcounts when ctrlreg[1] validation fails

### Path from attacker to the line
1. PV64 guest invokes `__HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, arg)` -> `do_vcpu_op()` (`xen/arch/x86/domain.c:1672, 1754`).
2. `common_vcpu_op()` (`xen/common/domain.c:2159-2163`) -> `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1642`) -> `default_initialise_vcpu()` (`xen/common/domain.c:1991-2008`) -> `arch_set_info_guest(v, ctxt)` (`xen/arch/x86/domain.c:1122`).

### What the attacker controls and what goes wrong
The PV64 guest controls `c.nat->ctrlreg[3]` (kernel L4 MFN) and `c.nat->ctrlreg[1]` (user L4 MFN) in `struct vcpu_guest_context`.

In `xen/arch/x86/domain.c:1541-1600`:
```c
    else if ( !compat )
    {
        v->arch.guest_table = pagetable_from_page(cr3_page);
        if ( c.nat->ctrlreg[1] )
        {
            cr3_mfn = _mfn(xen_cr3_to_pfn(c.nat->ctrlreg[1]));
            cr3_page = get_page_from_mfn(cr3_mfn, d);

            if ( !cr3_page )
                rc = -EINVAL;
            else
            {
                rc = get_page_type_preemptible(cr3_page, PGT_root_page_table);
                switch ( rc )
                {
                case -EINTR:
                    rc = -ERESTART;
                    /* Fallthrough */
                case -ERESTART:
                    v->arch.old_guest_ptpg = NULL;
                    v->arch.old_guest_table =
                        pagetable_get_page(v->arch.guest_table);
                    v->arch.old_guest_table_partial = false;
                    v->arch.guest_table = pagetable_null();
                    break;
                default:
                    if ( cr3_page == current->arch.old_guest_table )
                        cr3_page = NULL;
                    break;
                case 0:
                    if ( VM_ASSIST(d, m2p_strict) )
                        zap_ro_mpt(cr3_mfn);
                    break;
                }
            }
            if ( !rc )
               v->arch.guest_table_user = pagetable_from_page(cr3_page);
        }
    }
    ...
    if ( rc )
    {
        if ( cr3_page )
            put_page(cr3_page);
        pv_destroy_gdt(v);
        return rc;
    }
```

When `c.nat->ctrlreg[3]` specifies a valid L4 page `P1`, `arch_set_info_guest()` acquires a general ref (`1505`) and `PGT_root_page_table` type ref (`1519`) on `P1` and stores it into `v->arch.guest_table` at line 1543. If `c.nat->ctrlreg[1]` is non-zero and fails with any non-`-ERESTART` error (either `get_page_from_mfn` returns `NULL` at line 1550 for an invalid/unowned MFN, or `get_page_type_preemptible` fails with `-EINVAL` at line 1571 for a writable or invalid page), neither branch clears `v->arch.guest_table` or saves it into `v->arch.old_guest_table`. Lines 1594-1600 put only the second `cr3_page` (or `NULL`), destroy the GDT, and return `-EINVAL` while leaving `v->is_initialised == 0`, `_VPF_in_reset` set, and `v->arch.guest_table == pagetable_from_page(P1)`.

On the very next `VCPUOP_initialise` call on the same vCPU `v`, `v->is_initialised` is still `0`, so `arch_set_info_guest()` runs again and line 1543 unconditionally overwrites `v->arch.guest_table = pagetable_from_page(cr3_page)` without releasing the previous `P1`'s general reference or `PGT_l4_page_table` type reference.

### Consequences
- **[shown] Unbounded deterministic page general-ref and type-ref leak**: each failed-then-retried `VCPUOP_initialise` call permanently leaks +1 general reference and +1 `PGT_l4_page_table` type reference on `P1` (with zero races, zero preemption, and only 2 vCPUs).
- **[shown] Permanent zombie domain and host RAM leak on domain destruction**: when `d` is destroyed, `vcpu_destroy_pagetables(v)` releases only the final `v->arch.guest_table`, not overwritten earlier pages; `relinquish_memory()` (`xen/arch/x86/domain.c:2289-2440`) drops `PGC_allocated` and devalidates `P1`'s L4 entries, but never decrements the leaked general ref (`count_info >= 1`) or leaked `type_info` count (`>= 1`). Thus `P1` can never be freed (`d->tot_pages > 0` forever), leaving `d` as an indestructible zombie domain retaining `struct domain`, per-domain Xen heap objects, and every leaked L4 page until host reboot.

### Preconditions under Qubes defaults
- Requires a **PV64 domain** with `max_vcpus >= 2` (vCPU 0 running, vCPU 1 uninitialised). No race condition, no preemption, and no 3rd vCPU are needed.
- Under Qubes OS defaults: AppVMs default to PVH (`qubesvm.py:268`), driver domains default to HVM (`qubesvm.py:262-263`), and PV64 stub domains have `max_vcpus = 1` (`libxl_dm.c:2085`). Any user-configured PV64 qube (`virt_mode=pv`) inherits default `vcpus = 2` (`qubesvm.py:903`) and can trigger this deterministically in two hypercalls.

### Decisive observation for a lab test
In a 2-vCPU PV64 domain (vCPU 1 uninitialised), call `VCPUOP_initialise(1)` twice from vCPU 0: first with valid L4 page `P1` in `ctrlreg[3]` and invalid MFN `~0UL` in `ctrlreg[1]` (returns `-EINVAL`), then with `ctrlreg[3]=P1` (or `P2`) and `ctrlreg[1]=0` (returns `0`). Destroy the domain and observe that `xl list` / `xen-diag` retains the domain as a zombie (`dying`, `tot_pages >= 1`, `P1` general ref and `PGT_l4_page_table` type count remaining non-zero).

### Duplicate search
- Newest upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` 4.23-unstable, `HEAD` `6d59811c3e`): `git log -L 1500,1605:xen/arch/x86/domain.c` confirms lines 1548-1600 are unchanged and still leak `v->arch.guest_table` on non-`-ERESTART` `ctrlreg[1]` failure.
- `xsa-history.tsv`: no XSA fixes this leak.
- Tracker `/srv/qubes-lab/tracker`: grep for `arch_set_info_guest` and `guest_table` returned no matching finding or proof.

### Comparison with r43
- `r43` (`xen/arch/x86/domain.c:1448-1505`, Xen 4.19.6-9) has the exact same code and the exact same leak.

### Variants checked (`xenidx.py`)
- Ran `xenidx.py similar r44:xen/arch/x86/domain.c:arch_set_info_guest -k 12` and `xenidx.py query --tree r44 "store validated guest_table page table reference then fail on second page table without releasing first" -k 12`:
  - `xen/arch/x86/hvm/domain.c:arch_set_info_hvm_guest` (290-324): assigns `v->arch.guest_table` only in shadow mode (`CONFIG_SHADOW_PAGING` is disabled in Qubes) and has no error return after line 303 (`v->is_initialised = 1` unconditionally); safe.
  - `xen/arch/x86/mm.c:new_guest_cr3` (3295-3406) and `MMUEXT_NEW_USER_BASEPTR` (3690-3745): validate the new page before updating `guest_table`/`guest_table_user` and release the old MFN immediately after; safe.
  - `xen/arch/x86/pv/domain.c:release_compat_l4` (142-148): teardown helper only; safe.

### Optional features / modes / parameters
- `virt_mode=pv` (PV64 domain): Qubes default is `pvh` for AppVMs and `hvm` for PCI driver domains (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`); user-configured in dom0, not guest-modifiable.
- Stubdomain `max_vcpus`: hardcoded to `1` in `tools/libs/light/libxl_dm.c:2085`; not guest-modifiable.
- `vcpus`: Qubes default is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`), user-configured in dom0, not guest-modifiable.
- `CONFIG_PV=y`: enabled in Qubes `xen/.config`.

### Ratings
- `defect: high` — deterministic, race-free refcount leak in a guest-callable hypercall creating indestructible zombie domains and permanent host RAM leaks.
- `trigger under Qubes defaults: low` — default Qubes domains are PVH/HVM or 1-vCPU PV64 stub domains; requires a non-default `virt_mode=pv` qube (with default `vcpus=2`).

---

## LEAD X44-0003-03 | xen/arch/x86/domain.c:1705 | Unpatched XSA-552 in r44: remote VCPUOP_register_vcpu_time_memory_area races with time_guest_area unmap

### Path from attacker to the line
1. Any 2-vCPU HVM, PVH, or PV64 guest invokes `__HYPERVISOR_vcpu_op(VCPUOP_register_vcpu_time_memory_area, target_vcpuid, arg)` from vCPU A (`target_vcpuid != current->vcpu_id`) -> `do_vcpu_op()` (`xen/arch/x86/domain.c:1672, 1691-1708`) (or 32-bit HVM `compat_vcpu_op()` at `xen/arch/x86/x86_64/domain.c:96-114`).
2. Line 1705 calls `force_update_vcpu_system_time(v)` -> `__update_vcpu_system_time(v, 1)` (`xen/arch/x86/time.c:1757-1786`) -> `update_secondary_system_time(v, &_u)` (`xen/arch/x86/time.c:1803-1814`) -> `write_time_guest_area(map, u)` (`xen/arch/x86/time.c:1788-1801`).
3. Concurrently, vCPU B (the target `v` itself, or a third vCPU) invokes `__HYPERVISOR_vcpu_op(VCPUOP_register_vcpu_time_phys_area, target_vcpuid, arg)` -> `do_vcpu_op()` (`xen/arch/x86/domain.c:1710-1731`) -> `map_guest_area(v, ~0ULL, sizeof(vcpu_time_info_t), &v->arch.time_guest_area, time_area_populate)` (`xen/common/domain.c:1848-1958`).

### What the attacker controls and what goes wrong
The guest controls `vcpuid` (targeting another vCPU `v != current`) and the concurrent registration/unregistration (`gaddr = ~0ULL`) of `v->arch.time_guest_area`.

In `xen/arch/x86/domain.c:1691-1708`:
```c
    case VCPUOP_register_vcpu_time_memory_area:
    {
        struct vcpu_register_time_memory_area area;

        rc = -EFAULT;
        if ( copy_from_guest(&area, arg, 1) )
            break;

        if ( !guest_handle_okay(area.addr.h, 1) )
            break;

        rc = 0;
        v->arch.time_info_guest = area.addr.h;

        force_update_vcpu_system_time(v);

        break;
    }
```
And in `xen/arch/x86/time.c:1803-1814`:
```c
bool update_secondary_system_time(struct vcpu *v,
                                  struct vcpu_time_info *u)
{
    XEN_GUEST_HANDLE(vcpu_time_info_t) user_u = v->arch.time_info_guest;
    struct vcpu_time_info *map = v->arch.time_guest_area.map;
    struct guest_memory_policy policy = { .nested_guest_mode = false };

    if ( map )
    {
        write_time_guest_area(map, u);
        return true;
    }
```

`do_vcpu_op` does not require `v == current`, does not pause `v`, and does not acquire `domain_lock(d)` around setting `v->arch.time_info_guest` or calling `force_update_vcpu_system_time(v)`. Meanwhile, `map_guest_area()` (`xen/common/domain.c:1894-1955`) pauses only `v` (if `v != current`) and never pauses the calling vCPU in `VCPUOP_register_vcpu_time_memory_area`; it swaps `v->arch.time_guest_area.map` / `.pg` under `domain_lock(d)` and immediately calls `unmap_domain_page_global(...)` and `put_page_and_type(pg)` (`xen/common/domain.c:1953-1954`) while vCPU A is dereferencing the stale global vmap pointer `map` inside `write_time_guest_area(map, u)`.

### Consequences
- **[shown] Ring-0 hypervisor crash (`#PF` on unmapped global vmap address)**: `write_time_guest_area(map, u)` writes 32 bytes to `map` after `unmap_domain_page_global()` has unmapped the page, triggering an unhandled page fault in Xen and crashing the host.
- **[inferred] Cross-domain / Xen memory corruption via vmap VA slot reuse**: if another domain or Xen immediately allocates the same global vmap VA slot via `__map_domain_page_global()` / `vmap()` before vCPU A completes `write_time_guest_area(map, u)`, the 32-byte write corrupts the newly mapped page.
- **[shown] Wrong-address-space copy and unlocked state mutation when `map == NULL`**: if `v->arch.time_guest_area.map` is `NULL`, `update_secondary_system_time(v, &_u)` copies to `v->arch.time_info_guest` using `current`'s address space rather than `v`'s and updates `v->arch.pv.pending_system_time` / `nested_guest_mode` without synchronization.

### Preconditions under Qubes defaults
- Any default Qubes AppVM (PVH, 2 vCPUs by default per `qubes-core-admin/qubes/vm/qubesvm.py:268, 903`) or HVM qube / driver domain (`sys-net`, `sys-usb`, 2 vCPUs by default) can reach both `VCPUOP_register_vcpu_time_memory_area` and `VCPUOP_register_vcpu_time_phys_area` directly via `__HYPERVISOR_vcpu_op`.
- `VCPUOP_register_vcpu_time_phys_area` is unconditionally enabled in `r44` (`domain.c:1715`: `if ( 0 /* TODO: ... */ )`).
- No non-default Xen config, XSM policy, or device passthrough is required.

### Decisive observation for a lab test
In a default 2-vCPU PVH or HVM qube running the `r44` hypervisor (Xen 4.22.0-1), run vCPU 1 in a loop registering and unregistering (`gaddr = ~0ULL`) `VCPUOP_register_vcpu_time_phys_area` on vCPU 1 while vCPU 0 repeatedly invokes `VCPUOP_register_vcpu_time_memory_area` targeting vCPU 1. Observe a Xen ring-0 page fault (`#PF`) in `write_time_guest_area` / `update_secondary_system_time` at a global vmap address.

### Duplicate search
- **Known issue — XSA-552** (previously found by this audit in `H3-xen-boundary/publish/11327-02-vcpu-time-area-race.md`, `XEN-KITS-PUBLIC/council/evidence-vcpu-time.md`, `XK-e2e`, and verified fixed in `EXP-U67/covered-clean.md` against `xsa552-4.22-2.patch`).
- `xsa-history.tsv`: lists `XSA-552:0f55dac2b9df(+13)` for `xen/arch/x86/domain.c`.
- Still **unpatched** in `r44` (`qubes-vmm-xen main` 4.22.0-1, `xen/arch/x86/domain.c:1691-1708`) and in `/srv/qubes-lab/repos/xen` `HEAD` (`6d59811c3e`, `xen/arch/x86/domain.c:1696`), because `qubes-vmm-xen main` has not yet added the XSA-552 patches that `r43` applied.

### Comparison with r43
- `r43` (Xen 4.19.6-9) is **already patched** by `0513-xsa552-4.19-1.patch` and `0514-xsa552-4.19-2.patch`, which replace the inline write and `force_update_vcpu_system_time(v)` with `update_vcpu_time_handle(v, area.addr.h)` (`r43` `xen/arch/x86/domain.c:1585-1645`) and restrict `VCPUOP_register_vcpu_time_phys_area` to `v == current`.

### Variants checked (`xenidx.py`)
- Ran `xenidx.py similar r44:xen/arch/x86/domain.c:do_vcpu_op -k 12` and `xenidx.py query --tree r44 "update remote vcpu guest_area map pointer without pausing vcpu or holding domain_lock" -k 12`:
  - `xen/arch/x86/x86_64/domain.c:compat_vcpu_op` (`96-114`): exact 32-bit HVM twin in `r44`, calling `force_update_vcpu_system_time(v)` without `v == current` or lock (also part of XSA-552).
  - `xen/common/domain.c:map_guest_area` (`1944`): calls `force_update_vcpu_system_time(v)` on `vcpu_info_area` registration after releasing `domain_lock(d)` while `v` is still paused, though still updating `time_guest_area.map` remotely (also fixed by XSA-552).
  - `xen/common/domain.c:common_vcpu_op` (`VCPUOP_register_runstate_memory_area`, `2318-2355`): copies directly to `area.addr.h` via `__copy_to_guest`, does not dereference `runstate_guest_area.map`.

### Optional features / modes / parameters
- `vcpus`: Qubes default is `2` (`qubes-core-admin/qubes/vm/qubesvm.py:903`), not guest-modifiable.
- `virt_mode`: applies to all Qubes default modes (`pvh`, `hvm`, and `pv`).
- `VCPUOP_register_vcpu_time_phys_area`: enabled unconditionally in `r44` (`domain.c:1715`).

### Ratings
- `defect: high` — ring-0 use-after-unmap / UAF write on a global vmap pointer (XSA-552, still unpatched in `r44` 4.22.0-1).
- `trigger under Qubes defaults: high` — directly triggerable by any default 2-vCPU PVH AppVM or HVM qube/driver domain on `r44` (already patched in `r43` 4.19.6-9).
