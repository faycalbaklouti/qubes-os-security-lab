# Findings — X43-0002 (`xen/arch/x86/domain.c:1079-2576`, tree `r43`)

## LEAD X43-0002-01 | xen/arch/x86/domain.c:1414 | PV64 arch_set_info_guest() reuses partially-demoted v->arch.old_guest_table as active guest_table

### Path from attacker to the line
1. Guest invokes hypercall `__HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, arg)` on an uninitialized secondary vCPU (`v != current`, `v->is_initialised == 0`).
2. `do_vcpu_op()` (`xen/arch/x86/domain.c:1610`) looks up `v = domain_vcpu(d, vcpuid)` (line 1616) and dispatches `default:` -> `common_vcpu_op()` (line 1695).
3. `common_vcpu_op()` (`xen/common/domain.c:1857-1866`) handles `VCPUOP_initialise` -> calls `arch_initialise_vcpu(v, arg)` (line 1861), creating a hypercall continuation (`__HYPERVISOR_vcpu_op`, `"iih"`) whenever `rc == -ERESTART` (lines 1862-1864).
4. `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1529-1549`) takes the `else` branch for PV64 (`!is_hvm_vcpu(v)`, line 1546) -> `default_initialise_vcpu(v, arg)`.
5. `default_initialise_vcpu()` (`xen/common/domain.c:1689-1711`) copies `struct vcpu_guest_context` fresh from guest memory via `copy_from_guest(ctxt, arg, 1)` on every call and every continuation retry (line 1698), acquires `domain_lock(d)` (line 1704), checks `v->is_initialised ? -EEXIST` (line 1705), and calls `arch_set_info_guest(v, ctxt)` (`xen/arch/x86/domain.c:1090`).

### What the attacker controls and what goes wrong
The PV64 guest controls the `struct vcpu_guest_context` buffer at `arg`, including `c.nat->ctrlreg[3]` (kernel L4 MFN) and `c.nat->ctrlreg[1]` (user L4 MFN), and can mutate that guest memory between hypercall continuation retries because `default_initialise_vcpu()` re-reads `arg` with `copy_from_guest()` on every restart.

In `arch_set_info_guest()` (`xen/arch/x86/domain.c:1409-1474`):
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
    if ( rc )
        /* handled below */;
    else if ( !compat )
    {
        v->arch.guest_table = pagetable_from_page(cr3_page);
        if ( c.nat->ctrlreg[1] )
        {
            cr3_mfn = _mfn(xen_cr3_to_pfn(c.nat->ctrlreg[1]));
            cr3_page = get_page_from_mfn(cr3_mfn, d);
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

And in `put_old_guest_table()` (`xen/arch/x86/mm.c:3179-3196`):
```c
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

Missing check: line 1414 tests `cr3_page == v->arch.old_guest_table` without checking `!v->arch.old_guest_table_partial`.

State transition when a guest supplies values across continuations:
1. First entry: `ctrlreg[3]` names a valid unpinned L4 page `P_A` (promoted to `PGT_l4_page_table | PGT_validated`, type count 1); `ctrlreg[1]` names a large page-table hierarchy `P_B` whose promotion is preempted (`-ERESTART`). Lines 1470-1473 store `v->arch.old_guest_table = P_A` with `v->arch.old_guest_table_partial = false`, clear `v->arch.guest_table`, and return `-ERESTART`.
2. First continuation retry: the guest changes `c.nat->ctrlreg[3]` in memory to a different page `P_C != P_A`. Line 1414 is false, so line 1422 calls `put_old_guest_table(v)`. `_put_page_type(P_A, PTF_preemptible, NULL)` clears `PGT_validated` and begins demoting `P_A`'s L4 entries (`demote_l4_table()`). If demotion is preempted (`rc == -ERESTART`), `P_A` is left with `PGT_partial` set (not `PGT_validated`), some L4 entries already demoted (`put_page_from_l4e()` dropped child L3/L2/L1 type references while leaving the raw L4 PTEs in `P_A`), and `put_old_guest_table()` line 3194 sets `v->arch.old_guest_table_partial = true` while keeping `v->arch.old_guest_table = P_A`, returning `-ERESTART`.
3. Second continuation retry: the guest changes `c.nat->ctrlreg[3]` back to `P_A` (and `ctrlreg[1]` to `0`). Line 1414 (`cr3_page == v->arch.old_guest_table`) matches despite `v->arch.old_guest_table_partial == true`. Lines 1416-1417 clear `v->arch.old_guest_table = NULL` and drop the temporary `get_page_from_mfn()` reference, bypassing `get_page_type_preemptible()`. Line 1447 installs `v->arch.guest_table = pagetable_from_page(P_A)`, line 1512 sets `v->is_initialised = 1`, and line 1517 calls `update_cr3(v)`.

Consequences:
- **Active CR3 installed on an unvalidated, partially-demoted `PGT_partial` L4 page (`shown`)**: `v->arch.guest_table` points to `P_A` with `PGT_partial` set and `PGT_validated` clear, while `P_A`'s raw L4 PTEs still reference child L3/L2/L1 pages whose page-table type references have already been dropped.
- **Host crash via `BUG_ON` on subsequent teardown or CR3 switch (`shown`)**: when `v` switches CR3 (`new_guest_cr3()`) or is reset/destroyed (`vcpu_destroy_pagetables()`), `put_page_and_type_preemptible(P_A)` enters `_put_page_type()` without `PTF_partial_set` and immediately hits `BUG_ON((x & PGT_partial) || !((x & PGT_validated) || page_get_owner(page)->is_dying))` at `xen/arch/x86/mm.c:2815-2816`, crashing the host.
- **Writable page-table aliasing / arbitrary physical memory read-write (`inferred`)**: before tearing down `v`, because child L3/L2/L1 pages released during partial demotion of `P_A` have zero page-table type counts while remaining reachable from `P_A`'s hardware CR3, the guest can retype those child pages as `PGT_writable_page`, write arbitrary unvalidated PTEs into them, and have `v` access arbitrary host physical memory through `P_A`.

### Preconditions under Qubes defaults
- Domain type: requires a **PV64 domain with at least 2 vCPUs** (`max_vcpus >= 2`), because `vcpu0` is already initialized by dom0 before guest execution (`v->is_initialised == 1` returns `-EEXIST` in `default_initialise_vcpu()`), and `arch_initialise_vcpu()` routes HVM/PVH domains to `arch_set_info_hvm_guest()`.
- Qubes defaults: default AppVMs run in `pvh` mode, default HVM/PCI qubes run in `hvm` mode, and their PV64 Linux stub domains are created with `max_vcpus = 1` hardcoded in `libxl_dm.c:2329`. Only a non-default PV64 domain with `vcpus >= 2` (`qvm-prefs <vm> virt_mode pv`) meets the precondition.
- Config: `CONFIG_PV=y`, `CONFIG_PV32=n`, `CONFIG_XSM=n` (all match `r43` `xen/.config`).
- XSM: dummy policy (`CONFIG_XSM=n`); `VCPUOP_initialise` requires no XSM privilege beyond operating on `current->domain`.
- Unknown / not established: whether any custom Qubes configuration or user-enabled PV qube (`virt_mode=pv`) or non-standard stubdom setup runs with `vcpus >= 2` in practice; in stock Qubes OS 4.3 defaults, no domain created by default is both PV64 and multi-vCPU (except dom0, which is trusted).

### Decisive observation for a lab test
In a multi-vCPU PV64 test guest (`vcpus >= 2`) calling `VCPUOP_initialise` on `vcpu1` with an unpinned multi-L3-entry `P_A` in `ctrlreg[3]` and a large `P_B` in `ctrlreg[1]`, observe across the two preemption continuations (switching `ctrlreg[3]` from `P_A` -> `P_C` -> `P_A`) that:
1. `VCPUOP_initialise` returns `0` and sets `vcpu1->is_initialised = 1` with `vcpu1->arch.guest_table` pointing to `P_A` while `P_A->u.inuse.type_info` still has `PGT_partial` set and `PGT_validated` clear.
2. Subsequent `MMUEXT_NEW_BASEPTR` on `vcpu1` or `xl destroy` of the domain triggers the `BUG_ON((x & PGT_partial) || ...)` panic in `_put_page_type()` (`xen/arch/x86/mm.c:2815`) on Xen console, or before destruction `P_A`'s demoted child L3 page accepts a `PGT_writable_page` mapping while still installed in `vcpu1`'s active L4 table.

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`)**: `git log -L 1500,1590:xen/arch/x86/domain.c` shows the line `else if ( cr3_page == v->arch.old_guest_table )` is unchanged since commit `c40b33d726` (XSA-299, `"x86/mm: Don't drop a type ref unless you held a ref to begin with"`) and remains unfixed at HEAD (`xen/arch/x86/domain.c:1514`).
- **`xsa-history.tsv`**: XSA-299 (`c40b33d726`) added `old_guest_table_partial` at `domain.c:1472` but did not guard the reuse branch at `domain.c:1414`; no subsequent XSA fixes it.
- **Tracker (`/srv/qubes-lab/tracker`)**: grep for `arch_set_info_guest` shows this exact defect was already reported for `r44` as `LEAD X44-0003-01` (`/srv/qubes-lab/tracker/work/XF44-0003/FINDINGS.md:3`, verified under `XV-001B` / `XV-011`). Confirmed here as also present in `r43` (`xen/arch/x86/domain.c:1414`).

### Comparison with `r44`
Identical vulnerable code is present in `r44` at `xen/arch/x86/domain.c:1509-1513` (`else if ( cr3_page == v->arch.old_guest_table )` without checking `!v->arch.old_guest_table_partial`).

### Variants checked
- Ran `xenidx.py similar r43:xen/arch/x86/domain.c:arch_set_info_guest -k 15` and `xenidx.py query --tree r43 "reusing old_guest_table without checking old_guest_table_partial or PGT_partial" -k 15`, plus full-tree grep for `old_guest_table` in `r43/xen/arch/x86/`.
- Checked hits:
  - `xen/arch/x86/mm.c:put_old_guest_table()` (3179-3216): respects `v->arch.old_guest_table_partial` via `PTF_partial_set` (3188) and updates `v->arch.old_guest_table_partial = (rc == -ERESTART)` (3194) — this is the helper that creates the `partial = true` state reused by `arch_set_info_guest()`.
  - `xen/arch/x86/mm.c:vcpu_destroy_pagetables()` (3218-3293): calls `put_old_guest_table(v)` at entry (3222), never reuses `old_guest_table` as an active CR3, and sets `old_guest_table_partial = (rc == -ERESTART)` (3280). No variant.
  - `xen/arch/x86/mm.c:new_guest_cr3()` (3296-3407): calls `put_old_guest_table(curr)` at entry (3335), compares only against current `curr->arch.guest_table` (3339-3344), never reuses `old_guest_table`. No variant.
  - `xen/arch/x86/mm.c:do_mmuext_op()` (`MMUEXT_PIN_*`, `MMUEXT_UNPIN_TABLE`, `MMUEXT_NEW_USER_BASEPTR`, 3465-3750): drains `put_old_guest_table(curr)` at entry (3465) and breaks out of the loop whenever `curr->arch.old_guest_table` is non-NULL (3516), never reusing `old_guest_table`. No variant.
  - `xen/arch/x86/mm.c:do_mmu_update()` (4007-4280): drains `put_old_guest_table(curr)` at entry (4007) and breaks out on non-NULL `curr->arch.old_guest_table` (4063). No variant.
  - `xen/arch/x86/hvm/domain.c:arch_set_info_hvm_guest()` (103-326): HVM/PVH initialization, does not use PV page-table refs or `old_guest_table`. No variant.
  - `xen/arch/x86/pv/domain.c:switch_compat()` (231-302): PV32-only (`CONFIG_PV32=n`), does not reuse `old_guest_table`. No variant.

### Optional features, modes, and parameters
- `virt_mode=pv` (PV64 domain): Qubes default is `pvh` for AppVMs and `hvm` for PCI/HVM qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`), with `pv` available as a user-configurable property (`qubesvm.py:180,840`). Guest cannot change `virt_mode`.
- `max_vcpus >= 2` on PV64 domain: Qubes PV64 Linux stub domains (`templates/libvirt/xen.xml:196-197`) are hardcoded to `dm_config->b_info.max_vcpus = 1` in libxl (`tools/libs/light/libxl_dm.c:2329`). Regular qubes configured with `virt_mode=pv` inherit `<vcpu placement="static">{{ vm.vcpus }}</vcpu>` (`templates/libvirt/xen.xml:20`, default `vcpus=2`). Guest cannot change `max_vcpus`.
- `CONFIG_PV=y` (`r43/xen/.config`): enabled by default in Qubes Xen packages; guest cannot change.
- `CONFIG_XSM=n` (`r43/xen/.config`): disabled by default in Qubes Xen packages; guest cannot change.

### Ratings
- `defect: high` — Clear, unpatched missing `!v->arch.old_guest_table_partial` check in `arch_set_info_guest()` that installs a partially-demoted `PGT_partial` L4 page table as a vCPU's active CR3, leading to `BUG_ON` host crash and dangling L4 PTEs over released child page-table pages.
- `trigger under Qubes defaults: low` — Requires a multi-vCPU PV64 guest (`vcpus >= 2`); under Qubes defaults AppVMs are PVH, driver domains are HVM, and PV64 Linux stub domains have `max_vcpus = 1` hardcoded in `libxl_dm.c:2329`, so only a non-default user-configured multi-vCPU PV64 qube (`virt_mode=pv`) can reach it.

---

## LEAD X43-0002-02 | xen/arch/x86/domain.c:1447 | PV64 arch_set_info_guest() leaks v->arch.guest_table page and type references on non-restart ctrlreg[1] failure

### Path from attacker to the line
1. Guest invokes hypercall `__HYPERVISOR_vcpu_op(VCPUOP_initialise, vcpuid, arg)` on an uninitialized secondary vCPU (`v != current`, `v->is_initialised == 0`).
2. `do_vcpu_op()` (`xen/arch/x86/domain.c:1610,1616,1695`) -> `common_vcpu_op()` (`xen/common/domain.c:1857-1861`) -> `arch_initialise_vcpu()` (`xen/arch/x86/domain.c:1529,1546`) -> `default_initialise_vcpu()` (`xen/common/domain.c:1689,1698,1704-1705`) -> `arch_set_info_guest()` (`xen/arch/x86/domain.c:1090`).

### What the attacker controls and what goes wrong
The PV64 guest controls `c.nat->ctrlreg[3]` (kernel L4 MFN) and `c.nat->ctrlreg[1]` (user L4 MFN) in `struct vcpu_guest_context`.

In `arch_set_info_guest()` (`xen/arch/x86/domain.c:1443-1504`):
```c
    if ( rc )
        /* handled below */;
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

Missing rollback:
1. Lines 1410-1436 acquire a general page reference (`get_page_from_mfn`) and a `PGT_root_page_table` type reference (`get_page_type_preemptible`) on the `ctrlreg[3]` page `P_A`.
2. Line 1447 installs `P_A` into `v->arch.guest_table = pagetable_from_page(cr3_page)`.
3. When `c.nat->ctrlreg[1]` is non-zero and fails with any error other than `-EINTR`/`-ERESTART` — either `!cr3_page` (`rc = -EINVAL` at line 1454, e.g. invalid/unowned MFN) or `get_page_type_preemptible()` failing with `-EINVAL` (lines 1475-1478, e.g. a writable page) — `v->arch.guest_table` is NOT released and NOT moved to `v->arch.old_guest_table` (only `case -ERESTART:` at lines 1463-1474 does that).
4. Lines 1498-1504 only drop `cr3_page` (which was overwritten at line 1451 with the `ctrlreg[1]` lookup result, not `P_A`), destroy the GDT, and return `rc`, leaving `v->arch.guest_table == pagetable_from_page(P_A)`, `_VPF_in_reset` set, and `v->is_initialised == 0`.
5. Because `v->is_initialised` remains `0`, a second `VCPUOP_initialise` call on `v` passes the `v->is_initialised ? -EEXIST` gate in `default_initialise_vcpu()` (`xen/common/domain.c:1705`), validates a new (or the same) `ctrlreg[3]` page `P_B`, and unconditionally overwrites `v->arch.guest_table = pagetable_from_page(P_B)` at line 1447 without releasing `P_A`.

Consequences:
- **Permanent leak of general page reference and `PGT_root_page_table` type reference (`shown`)**: each failed `VCPUOP_initialise` with valid `ctrlreg[3]` + invalid non-zero `ctrlreg[1]` followed by another `VCPUOP_initialise` with valid `ctrlreg[3]` permanently leaks 1 general reference (`count_info`) and 1 `PGT_l4_page_table` type reference (`type_info`) on the overwritten `P_A`.
- **Permanent zombie domain and unreclaimable host RAM leak (`shown`)**: on domain teardown (`domain_relinquish_resources()`), `vcpu_destroy_pagetables(v)` only drops the final `v->arch.guest_table`, and `relinquish_memory()` (`domain.c:2285-2359`) drops `PGC_allocated` and devalidates `P_A` but never drops the leaked general reference or leaked type reference. `P_A`'s `count_info` remains `>= 1`, `free_domheap_page()` never runs for `P_A`, `d->tot_pages` remains `>= 1`, and the domain remains a permanent zombie holding leaked host memory until host reboot. Repeating the call across all eligible guest pages leaks the domain's entire memory allocation permanently.

### Preconditions under Qubes defaults
- Domain type: requires a **PV64 domain with at least 2 vCPUs** (`max_vcpus >= 2`), because `vcpu0` is already initialized before the guest starts and HVM/PVH domains use `arch_set_info_hvm_guest()`. No preemption timing race is needed (deterministic in two `VCPUOP_initialise` calls).
- Qubes defaults: default AppVMs are PVH, default HVM/PCI qubes are HVM, and PV64 Linux stub domains have `max_vcpus = 1` hardcoded in `libxl_dm.c:2329`. Only a non-default multi-vCPU PV64 qube (`virt_mode=pv`, `vcpus >= 2`) meets the precondition.
- Config: `CONFIG_PV=y`, `CONFIG_PV32=n`, `CONFIG_XSM=n`.
- XSM: dummy policy (`CONFIG_XSM=n`); `VCPUOP_initialise` operates on `current->domain` with no elevated privilege required.
- Unknown / not established: whether any deployed Qubes workflow runs untrusted multi-vCPU PV64 qubes; none are created under stock Qubes OS 4.3 defaults.

### Decisive observation for a lab test
In a multi-vCPU PV64 test guest (`vcpus >= 2`):
1. Invoke `VCPUOP_initialise` on `vcpu1` with a valid empty L4 MFN `P_A` in `ctrlreg[3]` and a non-zero invalid MFN in `ctrlreg[1]`, observing `-EINVAL`.
2. Invoke `VCPUOP_initialise` on `vcpu1` a second time with a valid L4 MFN `P_B` in `ctrlreg[3]` and `0` in `ctrlreg[1]`, observing `0`.
3. Destroy the test domain (`xl destroy`) and observe in `xl list` / `xl debug-keys d` that the domain remains stuck as a zombie (`dying`, `tot_pages >= 1`, `P_A` still referencing `d` with non-zero `count_info` and `type_info`).

### Duplicate search
- **Newest upstream (`ssh aws` `/srv/qubes-lab/repos/xen`, `dev-qubes` HEAD `119f9b8f47`)**: `git log -L 1500,1590:xen/arch/x86/domain.c` confirms lines 1548-1588 have the exact same missing cleanup on non-restart `ctrlreg[1]` failure and remain unfixed at HEAD.
- **`xsa-history.tsv`**: no XSA addresses this leak (XSA-299 commit `c40b33d726` only handled `case -ERESTART:`).
- **Tracker (`/srv/qubes-lab/tracker`)**: grep for `arch_set_info_guest` shows this exact defect was already reported for `r44` as `LEAD X44-0003-02` (`/srv/qubes-lab/tracker/work/XF44-0003/FINDINGS.md:114`, verified under `XV-011`). Confirmed here as also present in `r43` (`xen/arch/x86/domain.c:1447-1504`).

### Comparison with `r44`
Identical vulnerable code is present in `r44` at `xen/arch/x86/domain.c:1543-1600`.

### Variants checked
- Ran `xenidx.py similar r43:xen/arch/x86/domain.c:arch_set_info_guest -k 15` and `xenidx.py query --tree r43 "assign guest_table pagetable reference before validating second page table and leak on error" -k 15`.
- Checked hits:
  - `xen/arch/x86/mm.c:new_guest_cr3()` (3296-3407): validates the single new root table completely before updating `curr->arch.guest_table` (3350-3369), then drops the old root table. No variant.
  - `xen/arch/x86/mm.c:do_mmuext_op()` `MMUEXT_NEW_USER_BASEPTR` (3693-3750): validates `op.arg1.mfn` completely before assigning `curr->arch.guest_table_user` (3713-3731), then drops `old_mfn`. No variant.
  - `xen/arch/x86/mm.c:vcpu_destroy_pagetables()` (3218-3293): tears down `guest_table` and `guest_table_user` sequentially, saving any preempted page in `old_guest_table`. No variant.
  - `xen/arch/x86/pv/domain.c:switch_compat()` (231-302) / `setup_compat_l4()` (114-137) / `release_compat_l4()` (139-145): PV32-only (`CONFIG_PV32=n`), releases allocated L4 tables on error paths. No variant.
  - `xen/arch/x86/arch_set_info_guest()` compat branch (`domain.c:1489-1497`): PV32-only (`CONFIG_PV32=n`), does not validate a second `ctrlreg[1]` page. No variant.

### Optional features, modes, and parameters
- `virt_mode=pv` (PV64 domain): Qubes default is `pvh` for AppVMs and `hvm` for PCI/HVM qubes (`qubes-core-admin/qubes/vm/qubesvm.py:261-268`); `pv` is user-configurable (`qubesvm.py:180,840`). Guest cannot change `virt_mode`.
- `max_vcpus >= 2` on PV64 domain: Qubes PV64 Linux stub domains (`templates/libvirt/xen.xml:196-197`) are hardcoded to `dm_config->b_info.max_vcpus = 1` in libxl (`tools/libs/light/libxl_dm.c:2329`). Regular qubes configured with `virt_mode=pv` use `<vcpu placement="static">{{ vm.vcpus }}</vcpu>` (`templates/libvirt/xen.xml:20`, default `vcpus=2`). Guest cannot change `max_vcpus`.
- `CONFIG_PV=y` and `CONFIG_XSM=n` (`r43/xen/.config`): Qubes defaults; guest cannot change.

### Ratings
- `defect: high` — Deterministic, unpatched general-ref and `PGT_root_page_table` type-ref leak on a straightforward `ctrlreg[1]` validation failure path in `arch_set_info_guest()`, allowing permanent zombie domains and unreclaimable host memory leaks.
- `trigger under Qubes defaults: low` — Requires a multi-vCPU PV64 guest (`vcpus >= 2`); under Qubes defaults AppVMs are PVH, driver domains are HVM, and PV64 Linux stub domains are hardcoded to `max_vcpus = 1` in `libxl_dm.c:2329`, so only a non-default user-configured multi-vCPU PV64 qube (`virt_mode=pv`) can reach it.
