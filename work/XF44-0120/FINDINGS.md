# Leads: X44-0120 (`xen/arch/x86/mm/p2m-ept.c:1-1488`)

Source tree: `r44` (Xen 4.22.0 + qubes-vmm-xen `main`).
Newest upstream check: `/srv/qubes-lab/repos/xen` HEAD `119f9b8f47` (dev-qubes / 4.23-unstable).
Comparison tree: `r43` (Xen 4.19.6 + qubes-vmm-xen `release4.3`).

---

## LEAD X44-0120-01 | xen/arch/x86/mm/p2m-ept.c:1008 | Lockless ept_get_entry via get_gfn_query_unlocked races with p2m_teardown and ept_free_entry (UAF and torn reads)

### Entry point and call chain
- **Path A (stub domain targeting a dying HVM qube during teardown):**
  1. `do_hvm_op` (`xen/arch/x86/hvm/hvm.c:5113-5114`) -> `hvmop_get_mem_type` (`xen/arch/x86/hvm/hvm.c:5026-5079`).
  2. `hvmop_get_mem_type` looks up the target domain with `rcu_lock_domain_by_any_id(a.domid)` (`hvm.c:5037`, no `d->is_dying` check), checks `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` (`hvm.c:5041`, allowed for a stub domain whose `target == d`, `xen/include/xsm/dummy.h:548-553`), and calls `get_gfn_query_unlocked(d, a.pfn, &t)` (`hvm.c:5054`).
  3. `get_gfn_query_unlocked` (`xen/arch/x86/include/asm/p2m.h:541-548`) -> `_get_gfn_type_access(..., locked=0)` (`asm/p2m.h:477-481`) -> `p2m_get_gfn_type_access(..., locked=0)` (`xen/arch/x86/mm/p2m.c:295-308`, skips `gfn_lock` because `locked == 0`) -> `ept_get_entry` (`xen/arch/x86/mm/p2m-ept.c:1008-1117`) -> `ept_next_level` (`p2m-ept.c:313-364`).
  4. Concurrently, domain teardown runs `domain_kill` -> `domain_relinquish_resources` -> `paging_teardown(d)` (`xen/arch/x86/domain.c:2529`, `xen/arch/x86/mm/paging.c:784-790`) -> `hap_teardown(d, &preempted)` (`xen/arch/x86/mm/hap/hap.c:578-620`) -> `p2m_teardown(p2m_get_hostp2m(d), false, preempted)` (`xen/arch/x86/mm/p2m-basic.c:148-193`) -> `hap_free_p2m_page` (`hap.c:299-325`) -> `hap_free` (`hap.c:256-273`) -> `free_domheap_page(pg)` (`hap.c:269`) while `d` is still in `domain_hash` and `rcu_lock_domain_by_any_id` still returns `d`.
- **Path B (live multi-vCPU HVM/PVH qube or stubdom + guest):**
  1. Lockless reader via `get_gfn_query_unlocked` from `hvmop_get_mem_type` (`hvm.c:5054`, callable by any HVM/PVH qube on `DOMID_SELF` or by a stubdom on its target), HVM instruction/MMIO emulation (`xen/arch/x86/hvm/emulate.c:353,1855,1937,2016,2017,2157`; `xen/arch/x86/hvm/mmio.c:16`), MTRR lookups (`xen/arch/x86/hvm/mtrr.c:350`), or `ept_handle_violation` (`xen/arch/x86/hvm/vmx/vmx.c:3911,3941`) -> `ept_get_entry` (`p2m-ept.c:1008-1117`).
  2. Concurrent writer on another vCPU via `do_memory_op` (`xen/common/memory.c:1613`) -> `populate_physmap` (`memory.c:229-411`, `extent_order = 9`, 2 MiB) or `memory_exchange` (`memory.c:630-860`) -> `guest_physmap_add_page` -> `p2m_add_page` (`p2m.c:623-758`) -> `p2m_set_entry` (`p2m.c:422-453`) -> `ept_set_entry` (`p2m-ept.c:795-1005`) -> `ept_sync_domain` (`p2m-ept.c:971`) -> `ept_free_entry` (`p2m-ept.c:995`) -> `p2m_free_ptp` -> `hap_free_p2m_page` -> `hap_free` (`hap.c:274-275`, returning freed L1 page to `d->arch.paging.freelist`, where `paging_new_log_dirty_page` at `xen/arch/x86/mm/paging.c:45-59` or a subsequent EPT allocation reuses it).

### What the attacker controls and what goes wrong
The attacker controls `a.pfn` (the GFN being walked), the timing of `HVMOP_get_mem_type` or emulated memory accesses, and (in Path B) concurrent 2 MiB `XENMEM_populate_physmap` / `XENMEM_exchange` calls or (in Path A) domain page allocations on another domain or the stubdom itself after `free_domheap_page`.

`ept_get_entry` (`xen/arch/x86/mm/p2m-ept.c:1040-1109`) walks the live EPT tables without `p2m_lock`, checks `table[...].recalc` before `ept_next_level`, and reads `*ept_entry` directly from live memory eight separate times without `atomic_read_ept_entry()`:
```c
    for ( i = ept->wl; i > 0; i-- )
    {
        int ret;

    retry:
        if ( table[gfn_remainder >> (i * EPT_TABLE_ORDER)].recalc )
            recalc = 1;
        ret = ept_next_level(p2m, 1, &table, &gfn_remainder, i);
...
    index = gfn_remainder >> (i * EPT_TABLE_ORDER);
    ept_entry = table + index;

    if ( p2m_is_pod(ept_entry->sa_p2mt) )
    ...
    if ( is_epte_valid(ept_entry) )
    {
        *t = p2m_recalc_type(recalc || ept_entry->recalc,
                             ept_entry->sa_p2mt, p2m, gfn);
        *a = ept_entry->access;
        if ( sve )
            *sve = ept_entry->suppress_ve;

        mfn = _mfn(ept_entry->mfn);
```
Meanwhile, `p2m_teardown` (`xen/arch/x86/mm/p2m-basic.c:171-189`) clears the L4 root and immediately releases every L3, L2, and L1 EPT page through `hap_free` (`xen/arch/x86/mm/hap/hap.c:267-272`):
```c
    if ( unlikely(d->is_dying) )
    {
        free_domheap_page(pg);
        d->arch.paging.total_pages--;
        return;
    }
```
Consequences:
- **Use-after-free of L3/L2/L1 EPT page tables during teardown (`shown`):** `hvmop_get_mem_type` (`hvm.c:5037,5054`) does not reject dying domains and holds only `rcu_lock_domain(d)` (no `p2m_lock`), while `p2m_teardown` (`p2m-basic.c:148-193`) runs during `domain_relinquish_resources` before RCU destruction and frees all non-root EPT pages directly to `domheap` via `free_domheap_page`. Any lockless `ept_get_entry` walk that descended past L4 before `clear_domain_page` continues reading freed and potentially reallocated `domheap` pages as EPT tables.
- **Unmapped directmap dereference / hypervisor crash or cross-domain bit disclosure (`inferred`):** If a freed L3 or L2 page is reallocated and populated with non-EPT words whose low 3 bits are non-zero, bit 7 (`sp`) is 0, and bits 51:12 (`mfn`) name an unmapped MFN inside `DIRECTMAP_VIRT_START..DIRECTMAP_VIRT_END`, `ept_next_level` (`p2m-ept.c:361`) calls `map_domain_page(_mfn(e.mfn))` -> `mfn_to_virt(mfn)` (`xen/arch/x86/domain_page.c:75-80`), and the next level dereference triggers a ring-0 `#PF` (host crash). If `e.mfn` points to mapped physical RAM belonging to another domain or Xen, `ept_get_entry` reads the target word and `hvmop_get_mem_type` (`hvm.c:5055-5071`) maps its `sa_p2mt` bits into `a.mem_type` copied back to the caller.
- **Use-after-free of freed L1 tables on live domains (`shown`):** On a live domain, `ept_set_entry` (`p2m-ept.c:971,995`) calls `ept_sync_domain` (which only sends an empty IPI to `d->dirty_cpumask` and does not serialize against lockless hypervisor readers on `d`'s vCPUs or on a stubdom's PCPU) and then frees the old L1 table via `ept_free_entry` -> `hap_free` onto `d->arch.paging.freelist`, where `paging_new_log_dirty_page` (`paging.c:49`) or another EPT table allocation immediately clears and reuses it while `ept_get_entry` is still reading it.
- **Torn multi-reads of live leaf EPT entries (`shown`):** Unlike `ept_next_level:334`, `ept_get_entry:1075-1108` does not copy `*ept_entry` once with `atomic_read_ept_entry()`. Concurrent writes from `ept_set_entry` or `resolve_misconfig` can yield mismatched `(mfn, t, a, sve, recalc)` combinations (for example, `is_epte_valid` reading the old entry while `ept_entry->mfn` or `ept_entry->sa_p2mt` reads the new or zeroed entry).

### Preconditions under Qubes defaults and unknowns
- **Domain types:** Intel EPT host; Path A applies to any HVM qube with a PV64 Linux stubdom (`sys-net`, `sys-usb`, and HVM qubes) during domain teardown while the stubdom is still running. Path B applies to any HVM or PVH qube with `vcpus >= 2` (default `vcpus = 2`) or any HVM + stubdom pair.
- **Config & XSM:** XSM is disabled (`# CONFIG_XSM is not set` in `xen/.config`, `%define with_xsm 0` in `qubes-vmm-xen/xen.spec.in:25`), so the dummy policy permits `xsm_hvm_param(XSM_TARGET, d, HVMOP_get_mem_type)` for both self and target stubdom. `CONFIG_DEBUG` is off (`NDEBUG` active in `map_domain_page`).
- **What could not be established by source review alone:** Exact race-window width and whether `libxl` destroys the stubdom before or concurrently with `domain_kill(target)` under Qubes' `libvirt` teardown order (though a compromised stubdom or an HVM qube triggering self-crash/shutdown while the stubdom keeps issuing `HVMOP_get_mem_type` controls the call rate during `domain_relinquish_resources`).

### Decisive observation for a lab test
Instrument or trace `p2m_teardown` (`remove_root == false`) and `ept_get_entry` (with `locked == 0` via `HVMOP_get_mem_type` from a stubdom on a dying target HVM domain) to observe `ept_get_entry` / `ept_next_level` reading an EPT table MFN after `hap_free` has already returned that MFN to `free_domheap_page` (or, on a live 2-vCPU domain, `ept_get_entry` returning a torn `(mfn, p2mt)` pair or reading an L1 page after `ept_free_entry` returned it to `d->arch.paging.freelist`).

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `git log -L 1070,1115:xen/arch/x86/mm/p2m-ept.c` shows the last touch was `c80878c320` ("x86/mm: don't open-code p2m_is_pod()"); both `ept_get_entry` and `hvmop_get_mem_type` (`xen/arch/x86/hvm/hvm.c:5041-5063`) remain unchanged and unfixed.
- **`xsa-history.tsv`:** None of the 8 XSAs for `p2m-ept.c` address lockless `ept_get_entry` UAF or torn leaf reads.
- **Tracker (`/srv/qubes-lab/tracker`) and `docs/submissions.md`:** Zero matches for lockless `ept_get_entry` / `get_gfn_query_unlocked` UAF or `HVMOP_get_mem_type` teardown race.

### Comparison with `r43`
Present identically in `r43` (`xen/arch/x86/mm/p2m-ept.c:1005-1114`).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/mm/p2m-ept.c:ept_get_entry -k 10` and `xenidx.py query --tree r44 "lockless p2m page table walk without p2m lock racing with page table teardown or entry freeing" -k 10`:
  - `xen/arch/x86/mm/p2m-pt.c:p2m_pt_get_entry` (`768-934`, `similar` rank 2, score `0.9055`): **same defect, and more severe on AMD NPT**. Called locklessly via `get_gfn_query_unlocked` (`HVMOP_get_mem_type`, `emulate.c`, `mmio.c`, `svm.c:1605,1630`), lacks atomic reads even at L4/L3/L2 intermediate levels (`l4e_get_flags(*l4e)` followed by `l4e_get_mfn(*l4e)` at `:813-818`, repeated at L3 `:829-858` and L2 `:867+`), and races with `p2m_teardown` and `p2m_pt_set_entry` -> `p2m_free_entry`.
  - `xen/arch/x86/mm/p2m-ept.c:ept_walk_table` (`1119-1168`, `similar` rank 4, score `0.8467`): tracked separately as `X44-0120-02`.
  - `xen/arch/x86/mm/altp2m.c:altp2m_get_effective_entry` (`170-207`, `similar` rank 5, score `0.8382`): passes `locked=0` to `p2m_get_gfn_type_access(hp2m, ...)` at `:183`, but callers (`set_mem_access` via `p2m_set_mem_access` / `p2m_set_mem_access_multi`) hold `p2m_lock(hp2m)`.
  - `xen/arch/x86/mm/p2m-ept.c:ept_dump_p2m_table` (`1505-1570`, outside this chunk): also walks without `p2m_lock` and reads leaf fields non-atomically, but is only reachable via dom0/serial debug key `'D'`.

### Optional features, modes, and parameters
- **Intel EPT (`hap_enabled`):** Enabled by default on all Intel x86 hosts for HVM and PVH domains (`qubes-core-admin/templates/libvirt/xen.xml:38-55`). Guest cannot change.
- **Stub domain (`linux-stubdom`):** Enabled by default for HVM qubes (`qubes-core-admin/templates/libvirt/xen.xml:196-202`, `vm.features.check_with_template('linux-stubdom', True)`). Guest cannot change.
- **Multi-vCPU (`vcpus`):** Default `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-904`). Guest cannot change.
- **`memop-max-order` (`domu_max_order` / `ptdom_max_order`):** Default `CONFIG_DOMU_MAX_ORDER = PAGETABLE_ORDER` (9, 2 MiB) and `CONFIG_PTDOM_MAX_ORDER = CONFIG_HWDOM_MAX_ORDER = 12` (`xen/arch/x86/include/asm/config.h:18-19`, `xen/common/memory.c:59-67`); not overridden in `qubes-vmm-xen/config`. Guest cannot change.
- **XSM:** Disabled by default (`# CONFIG_XSM is not set`, `qubes-vmm-xen/xen.spec.in:25`). Guest cannot change.

### Ratings
- `defect: high` — Lockless EPT walk across freed/reallocated page tables during `p2m_teardown` and `ept_free_entry`, combined with eight non-atomic live reads of `*ept_entry`, creates a concrete hypervisor UAF and torn-read defect.
- `trigger under Qubes defaults: high` — Both `HVMOP_get_mem_type` (from any default HVM stubdom or HVM/PVH qube) and `XENMEM_populate_physmap(order=9)` / MMIO emulation are enabled under default Qubes OS configuration with zero optional features required; hitting the free/reallocation window is timing-dependent.

---

## LEAD X44-0120-02 | xen/arch/x86/mm/p2m-ept.c:1119 | Lockless ept_walk_table performs non-atomic multi-reads of live EPT entries on guest-triggerable EPT violations

### Entry point and call chain
1. Any HVM or PVH qube maps a grant reference (`GNTTABOP_map_grant_ref` -> `p2m_grant_map_rw` or `p2m_grant_map_ro`, which `ept_p2m_type_to_flags` at `p2m-ept.c:137-149` maps with `entry->x = 0`) and executes an instruction fetch from that GFN.
2. Hardware raises `EXIT_REASON_EPT_VIOLATION` -> `vmx_vmexit_handler` (`xen/arch/x86/hvm/vmx/vmx.c:4769`) -> `ept_handle_violation` (`xen/arch/x86/hvm/vmx/vmx.c:3874-3958`).
3. `ept_handle_violation` calls `hvm_hap_nested_page_fault` (`xen/arch/x86/hvm/hvm.c:1855-2099`). For an instruction fetch (`npfec.insn_fetch == 1`, `npfec.write_access == 0`) on a 4K `p2m_grant_map_rw` or `p2m_grant_map_ro` page with default `p2m_access_rwx`:
   - `violation` is `0` (`hvm.c:1934-1935`),
   - XSA-304 superpage shatter does not run because `page_order == 0` (`hvm.c:1943`),
   - MMIO / write-discard branch is skipped (`hvm.c:1995-2007`),
   - `p2m_is_ram(p2mt)` is false because `P2M_GRANT_TYPES` is excluded from `P2M_RAM_TYPES` (`hvm.c:2026`, `asm/p2m.h:81-99`),
   - `hvm_hap_nested_page_fault` returns `rc = fall_through = 0` (`hvm.c:2054,2099`).
4. On `ret == 0`, `ept_handle_violation` calls `ept_walk_table(d, gfn)` (`vmx.c:3953` -> `p2m-ept.c:1119-1168`) **without holding `p2m_lock`**, before `domain_crash(d)` (`vmx.c:3958`).

### What the attacker controls and what goes wrong
The attacker controls `gfn` (the faulting GPA) on vCPU 0 and concurrently invokes `XENMEM_populate_physmap` or `XENMEM_exchange` (`extent_order = 9`, 2 MiB) or grant unmap + map operations on vCPU 1 covering the 2 MiB region containing `gfn`.

`ept_walk_table` (`xen/arch/x86/mm/p2m-ept.c:1141-1163`) acquires no lock, prints at every level (widening the race window across console locking), and reads live `*ept_entry` four separate times without `atomic_read_ept_entry()`:
```c
    for ( i = ept->wl; i >= 0; i-- )
    {
        ept_entry_t *ept_entry, *next;
        u32 index;

        /* Stolen from ept_next_level */
        index = gfn_remainder >> (i*EPT_TABLE_ORDER);
        ept_entry = table + index;

        gprintk(XENLOG_ERR, " epte %"PRIx64"\n", ept_entry->epte);

        if ( (i == 0) || !is_epte_present(ept_entry) ||
             is_epte_superpage(ept_entry) )
            goto out;
        else
        {
            gfn_remainder &= (1UL << (i*EPT_TABLE_ORDER)) - 1;

            next = map_domain_page(_mfn(ept_entry->mfn));

            unmap_domain_page(table);

            table = next;
        }
    }
```
Consequences:
- **TOCTOU between present/superpage checks and `map_domain_page(_mfn(ept_entry->mfn))` (`shown`):** Between lines 1150-1151 (`!is_epte_present`, `is_epte_superpage`) and line 1157 (`ept_entry->mfn`), a concurrent `ept_set_entry` on vCPU 1 at level `i = 1` (L2 entry) can overwrite the middle entry with `p2m_invalid` (`epte = 0`) or a 2 MiB superpage. If overwritten with `0`, line 1157 passes `_mfn(0)` to `map_domain_page`, mapping host physical page 0 and logging a 64-bit word from host MFN 0 via `gprintk`.
- **Use-after-free read of freed L1 table page (`shown`):** If vCPU 1 replaces the L2 middle entry with a 2 MiB superpage and `ept_set_entry:995` frees the L1 page via `ept_free_entry` -> `hap_free` while vCPU 0 holds `table` pointing to that L1 page (note `ept_sync_domain` does not wait for `ept_walk_table` to finish), vCPU 0 reads from the freed/reused HAP pool page at `i = 0`.
- **Unmapped directmap dereference if ever raced at L3 (`i = 2`) (`inferred`):** Under Qubes defaults (`domu_max_order = 9`, `ptdom_max_order = 12` split into 2 MiB chunks by `p2m_set_entry`), unprivileged guests cannot install or clear 1 GiB (`i = 2`) entries via `XENMEM_populate_physmap` (unless a 1 GiB MMIO BAR is remapped in a driver domain). If an `i = 2` L3 middle entry were concurrently replaced with `0` or a 1 GiB RAM superpage, `ept_walk_table` would descend to `i = 1`, read host MFN 0 or guest-controlled RAM as an L2 entry, and pass an arbitrary 40-bit `ept_entry->mfn` to `map_domain_page`, causing a ring-0 `#PF` on an unmapped directmap address.
- **Self-limiting frequency (`shown`):** `ept_handle_violation` calls `domain_crash(d)` (`vmx.c:3958`) immediately after `ept_walk_table` returns, so each qube gets one trigger per boot. Also, `p2m_teardown` cannot race with `ept_walk_table` because `domain_kill` pauses all vCPUs before `domain_relinquish_resources` runs.

### Preconditions under Qubes defaults and unknowns
- **Domain types:** Any HVM or PVH qube on an Intel EPT host with `vcpus >= 2` (default `vcpus = 2`).
- **Config & XSM:** Standard Qubes defaults; grant table mapping is available to every qube (`GNTTABOP_map_grant_ref` on a self-granted or peer-granted frame).
- **What could not be established by source review alone:** Whether any PCI device passthrough configuration on Qubes creates a 1 GiB aligned MMIO BAR allowing an `i = 2` (`PAGE_ORDER_1G`) `ept_set_entry` update from a driver domain (unlikely on typical consumer NICs/USB controllers).

### Decisive observation for a lab test
On a 2-vCPU HVM or PVH guest on Intel EPT, have vCPU 0 trigger an instruction-fetch EPT violation on a mapped grant page while vCPU 1 concurrently updates the enclosing 2 MiB L2 entry via `XENMEM_populate_physmap(order=9)` (or instrument `ept_walk_table` to verify absence of `p2m_lock` and observe mismatched `epte` logged at line 1148 vs `mfn` mapped at line 1157 / MFN 0 mapped on concurrent clear).

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `git log -L 1118,1168:xen/arch/x86/mm/p2m-ept.c` shows the last touch was `04d0397392` ("x86: Make use of pagetable_get_mfn() where appropriate"); still unfixed.
- **`xsa-history.tsv`:** No XSA mentions `ept_walk_table`.
- **Tracker (`/srv/qubes-lab/tracker`) and `docs/submissions.md`:** Zero matches for `ept_walk_table`.

### Comparison with `r43`
Present identically in `r43` (`xen/arch/x86/mm/p2m-ept.c:1116-1165`).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/mm/p2m-ept.c:ept_walk_table -k 10` and `xenidx.py query --tree r44 "walk page table entries printing debug output without lock or atomic read" -k 10`:
  - `xen/arch/x86/mm/hap/nested_ept.c:nept_walk_tables` (`139-208`, `similar` rank 2, score `0.8690`): copies each entry once into `gw->lxe[lvl]` and pins guest pages via `map_domain_gfn` / `put_page` — not affected.
  - `xen/arch/x86/traps.c:show_page_walk` (`320-380`, `query` rank 1, score `0.8359`): copies each `l4e`/`l3e`/`l2e`/`l1e` once into a local variable and checks `mfn_valid(_mfn(mfn))` before mapping — not affected by TOCTOU or invalid-MFN mapping.
  - `xen/arch/x86/mm/p2m-ept.c:ept_dump_p2m_table` (`1505-1570`, `similar` rank 4, score `0.8367`): lockless with non-atomic leaf reads, but reachable only via dom0/serial debug key `'D'`.

### Optional features, modes, and parameters
- **Intel EPT (`hap_enabled`):** Default on Intel hosts for HVM/PVH qubes (`qubes-core-admin/templates/libvirt/xen.xml:38-55`). Guest cannot change.
- **Multi-vCPU (`vcpus`):** Default `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py:899-904`). Guest cannot change.
- **Grant tables:** Enabled by default (`libxl_create.c:657-659`). Guest can create and map grants within its grant limit.
- **`memop-max-order` (`domu_max_order`):** Default 9 (`xen/arch/x86/include/asm/config.h:18`). Guest cannot change.

### Ratings
- `defect: medium` — Clear lockless walk and 4-way non-atomic TOCTOU in `ept_walk_table`, though under default `domu_max_order=9` guest-controlled mutations only reach level `i = 1` (L1 UAF read or MFN-0 console log leak) and the domain crashes immediately afterward.
- `trigger under Qubes defaults: medium` — Reachable from any default 2-vCPU PVH/HVM qube on Intel EPT via grant-page instruction fetch plus concurrent `XENMEM_populate_physmap(order=9)`, constrained to one attempt per domain crash and a narrow race window.

---

## LEAD X44-0120-03 | xen/arch/x86/mm/p2m-ept.c:956 | Overwriting an L2/L3 non-leaf entry at target>0 frees the L1 table without updating p2m->ioreq.entry_count

### Entry point and call chain
1. **Setup by stub domain:** `do_dm_op` -> `XEN_DMOP_map_mem_type_to_ioreq_server` (`xen/arch/x86/hvm/dm.c:411-440`) registers an ioreq server for `HVMMEM_ioreq_server`, and `XEN_DMOP_set_mem_type` (`dm.c:221-285`) -> `p2m_change_type_one` (`xen/arch/x86/mm/p2m.c:820-842`) -> `p2m_set_entry(..., PAGE_ORDER_4K, p2m_ioreq_server, ...)` -> `ept_set_entry(..., target=0)` -> `atomic_write_ept_entry(..., 0)` -> `p2m_entry_modify(..., level=1)` (`xen/arch/x86/include/asm/p2m.h:1045-1064`) splits a 2 MiB region into an L1 page table and increments `p2m->ioreq.entry_count` for one or more 4K GFNs inside it.
2. **Overwrite by target HVM guest:** `do_memory_op` (`xen/common/memory.c:1613`) -> `populate_physmap` (`memory.c:229-411`, with `extent_order = 9 <= domu_max_order`) -> `guest_physmap_add_page` -> `p2m_add_page` (`xen/arch/x86/mm/p2m.c:623-758`) -> `p2m_set_entry(p2m, gfn, mfn, PAGE_ORDER_2M, p2m_ram_rw, ...)` (`p2m.c:422-453`) -> `ept_set_entry(p2m, gfn, mfn, 9, p2m_ram_rw, ...)` (`p2m-ept.c:795-1005`, `target = 1`).

### What the attacker controls and what goes wrong
A stub domain (holding `XSM_DM_PRIV` over its target HVM qube) controls `XEN_DMOP_map_mem_type_to_ioreq_server` and `XEN_DMOP_set_mem_type(..., HVMMEM_ioreq_server)`; the target HVM qube controls `XENMEM_populate_physmap` with `extent_order = 9` over the same 2 MiB-aligned GFN range.

In `p2m_add_page` (`xen/arch/x86/mm/p2m.c:687-705`), `p2m_is_special(ot)` checks `P2M_SPECIAL_TYPES` (`P2M_GRANT_TYPES | p2m_map_foreign | p2m_mmio_direct`, `asm/p2m.h:151-153`). Because `p2m_ioreq_server` is in `P2M_RAM_TYPES` (`asm/p2m.h:81-88`) and not `P2M_SPECIAL_TYPES`, `p2m_add_page` permits the 2 MiB replacement and calls `p2m_set_entry(..., PAGE_ORDER_2M, ...)`.

In `ept_set_entry` (`xen/arch/x86/mm/p2m-ept.c:879,956,994-995`):
```c
        old_entry = *ept_entry;
...
    rc = atomic_write_ept_entry(p2m, ept_entry, new_entry, target);
...
    if ( is_epte_present(&old_entry) )
        ept_free_entry(p2m, &old_entry, target);
```
And `atomic_write_ept_entry` (`p2m-ept.c:45-47`) calls `p2m_entry_modify(..., level + 1)` where `level = target = 1`, so `p2m_entry_modify` (`asm/p2m.h:1045-1053`) receives `level = 2` and returns `0` immediately without adjusting `p2m->ioreq.entry_count`:
```c
    if ( level != 1 || (nt == ot && mfn_eq(nfn, ofn)) )
        return 0;
```
`ept_free_entry` (`p2m-ept.c:229-245`) then frees the L1 page table page via `p2m_free_ptp` without scanning its 512 leaf entries.

Consequences:
- **Permanent leak of `p2m->ioreq.entry_count` (`shown`):** Every `p2m_ioreq_server` leaf in the freed L1 table leaves `p2m->ioreq.entry_count` permanently elevated by 1.
- **Per-domain functional breakage (`shown`):** Because `p2m->ioreq.entry_count` remains > 0:
  - `hap_enable_log_dirty` (`xen/arch/x86/mm/hap/hap.c:183`) permanently returns `-EBUSY` (blocking global log-dirty / live migration for that domain);
  - `p2m_set_ioreq_server` (`xen/arch/x86/mm/p2m.c:209`) permanently returns `-EBUSY` once the ioreq server unmaps `p2m_ioreq_server`, preventing any ioreq server from mapping `HVMMEM_ioreq_server` on that domain again;
  - `XEN_DMOP_map_mem_type_to_ioreq_server` with `flags == 0` (`xen/arch/x86/hvm/dm.c:423-439`) scans the full `0 .. max_mapped_pfn` range (with hypercall preemption every 256 GFNs) on unmap because `entry_count` never reaches 0.
- **No `p2m_map_foreign` refcount leak (`shown`):** `p2m_map_foreign` is in `P2M_SPECIAL_TYPES`, so `p2m_add_page:687-700` rejects any 2 MiB overwrite over foreign pages with `-EPERM` and `domain_crash(d)`. All consequences stay confined to the single HVM domain (no host crash or cross-domain impact).

### Preconditions under Qubes defaults and unknowns
- **Domain types:** An HVM qube (`sys-net`, `sys-usb`, or HVM qube) and its PV64 Linux stub domain (`XSM_DM_PRIV` for `XEN_DMOP_map_mem_type_to_ioreq_server` and `XEN_DMOP_set_mem_type`).
- **Config & XSM:** XSM is off; `domu_max_order = 9` permits 2 MiB `XENMEM_populate_physmap`. Stock in-tree QEMU in Qubes' stubdom does not invoke `HVMMEM_ioreq_server` (originally a XenGT interface), so triggering requires either a compromised stubdom calling the DMOPs or a workload that uses `HVMMEM_ioreq_server` plus the HVM guest calling `XENMEM_populate_physmap(order=9)`.
- **What could not be established by source review alone:** None (code paths and bounds are fully verified from source).

### Decisive observation for a lab test
Have an HVM domain's stubdom map `HVMMEM_ioreq_server` on one 4K GFN inside a 2 MiB-aligned range, then have the HVM domain invoke `XENMEM_populate_physmap` with `extent_order = 9` over that 2 MiB range, then have the stubdom unmap `HVMMEM_ioreq_server` (`flags = 0`) and attempt to re-map it (or enable global log-dirty): observe `-EBUSY` because `p2m->ioreq.entry_count` stays non-zero despite zero `p2m_ioreq_server` entries remaining in EPT.

### Duplicate search
- **Earlier audit / tracker note:** Already analyzed in `/srv/qubes-lab/runs/completion-20261212/H3-xen-boundary/logs/notes-08.md` (reviewing self-closed `QubesOS/qubes-issues#11327` item 08; verdict `HOLD`, classified as a real single-domain accounting bug rather than a cross-domain security vulnerability).
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `git log -L 950,998:xen/arch/x86/mm/p2m-ept.c` shows the last touch was `83432adeb8` (XSA-346); still unfixed.
- **`xsa-history.tsv`:** Not covered by any XSA.

### Comparison with `r43`
Present identically in `r43` (`xen/arch/x86/mm/p2m-ept.c:953,991-992`).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/mm/p2m-ept.c:ept_set_entry -k 10` and `xenidx.py query --tree r44 "replace intermediate page table entry with superpage and free L1 table without updating ioreq or foreign entry count" -k 10`:
  - `xen/arch/x86/mm/p2m-pt.c:p2m_pt_set_entry` (`567-765`, `similar` rank 3, score `0.8837`) and `p2m_free_entry` (`188-206`, `query` rank 9, score `0.7404`): **exact same defect on AMD NPT**. Replacing an L2 or L3 intermediate entry at `PAGE_ORDER_2M` (`695-749`) or `PAGE_ORDER_1G` (`629-663`) calls `write_p2m_entry(..., 2)` / `(..., 3)` (skipped by `p2m_entry_modify` because `level != 1`) and frees the L1 table in `p2m_free_entry` without decrementing `p2m->ioreq.entry_count`.

### Optional features, modes, and parameters
- **`HVMMEM_ioreq_server` DMOPs (`XEN_DMOP_map_mem_type_to_ioreq_server`, `XEN_DMOP_set_mem_type`):** Compiled in and reachable by any HVM stubdom (`XSM_DM_PRIV`) under Qubes defaults (`qubes-core-admin/templates/libvirt/xen.xml:196-202`), though unused by stock QEMU. Stubdom can invoke directly; guest cannot invoke DMOPs itself.
- **`memop-max-order` (`domu_max_order`):** Default 9 (`xen/arch/x86/include/asm/config.h:18`). Guest cannot change.
- **Intel EPT 2 MiB superpages (`hap_has_2mb`):** Enabled by default on Intel EPT hardware. Guest cannot change.

### Ratings
- `defect: medium` — Confirmed `p2m->ioreq.entry_count` accounting leak in both EPT and NPT, but confined to single-domain state (no memory corruption, info leak, or cross-domain impact).
- `trigger under Qubes defaults: low` — Requires a compromised stubdom (since stock QEMU never uses `HVMMEM_ioreq_server`) plus cooperation from the target HVM guest, with only self-domain DoS effects.

---

## LEAD X44-0120-04 | xen/arch/x86/mm/p2m-ept.c:336 | ept_next_level checks !is_epte_present before is_epte_superpage, breaking non-present superpages

### Entry point and call chain
1. **Creation of a non-present, non-PoD superpage:**
   - Either `XENMEM_access_op` (`xen/common/mem_access.c:32-70`) -> `p2m_set_mem_access` with `gfn == INVALID_GFN` (`xen/arch/x86/mm/mem_access.c:325-333`) sets `p2m->default_access` to `p2m_access_n`, `p2m_access_n2rwx`, or (when `!exec_sp`) `p2m_access_x`, followed by a 2 MiB or 1 GiB `p2m_add_page` -> `ept_set_entry` (`p2m-ept.c:915-956`),
   - Or `altp2m` propagation (`altp2m_get_effective_entry` at `xen/arch/x86/mm/altp2m.c:195-202`, or `p2m_altp2m_get_or_propagate` at `altp2m.c:295-302`) copies a host 2 MiB/1 GiB superpage into an altp2m whose `default_access` is `p2m_access_n`, `p2m_access_n2rwx`, or (when `!exec_sp`) `p2m_access_x`.
   - `ept_p2m_type_to_flags` (`p2m-ept.c:152-190`) clears `r = w = x = 0` (`!is_epte_present`) while `new_entry.sp = 1` (`is_epte_superpage` true) and `sa_p2mt = p2m_ram_rw` (`!p2m_is_pod`).
2. **Subsequent walk through the superpage:** Any 4K lookup (`ept_get_entry` at `p2m-ept.c:1047`, `ept_invalidate_emt_range` at `:426`) or 4K modification (`ept_set_entry` at `p2m-ept.c:843`, e.g. `p2m_mem_access_check` at `mem_access.c:167,194` or `set_mem_access` at `mem_access.c:295`) calls `ept_next_level` (`p2m-ept.c:313-364`).

### What the attacker controls and what goes wrong
In environments where `vm_event_monitor` or `altp2m` is active, a monitor or altp2m user (or a guest in altp2m mixed mode) sets `default_access` to `p2m_access_n` / `p2m_access_n2rwx` (or `p2m_access_x` with `!exec_sp`) and then triggers reads or 4K updates inside a superpage.

`ept_next_level` (`xen/arch/x86/mm/p2m-ept.c:336-358`) checks `!is_epte_present(&e)` before `is_epte_superpage(&e)`:
```c
    if ( !is_epte_present(&e) )
    {
        int rc;

        if ( p2m_is_pod(e.sa_p2mt) )
            return GUEST_TABLE_POD_PAGE;

        if ( read_only )
            return GUEST_TABLE_MAP_FAILED;

        next = ept_set_middle_entry(p2m, &e);
        if ( !next )
            return GUEST_TABLE_MAP_FAILED;

        if ( iommu_use_hap_pt(p2m->domain) )
            iommu_sync_cache(next, EPT_PAGETABLE_ENTRIES * sizeof(ept_entry_t));

        rc = atomic_write_ept_entry(p2m, ept_entry, e, next_level);
        ASSERT(rc == 0);
    }
    /* The only time sp would be set here is if we had hit a superpage */
    else if ( is_epte_superpage(&e) )
        return GUEST_TABLE_SUPER_PAGE;
```
Consequences:
- **Read walk misreports valid RAM superpage as MMIO hole (`shown`):** When `read_only` is true (`ept_get_entry:1047`), `ept_next_level` hits line 344 and returns `GUEST_TABLE_MAP_FAILED` instead of `GUEST_TABLE_SUPER_PAGE`. `ept_get_entry` then returns `INVALID_MFN` and `*t = p2m_mmio_dm`, causing `hvm_hap_nested_page_fault` to skip `p2m_mem_access_check` and misroute accesses to MMIO emulation.
- **Write walk silently destroys 511 subpage mappings (`shown`):** When `read_only` is false (`ept_set_entry:843` at `order = 0`), `ept_next_level` allocates a fresh empty L1 page table via `ept_set_middle_entry` and overwrites the L2/L3 superpage entry at line 353 instead of returning `GUEST_TABLE_SUPER_PAGE` so `ept_set_entry` would split it via `ept_split_super_page`. The other 511 4K subpages of the superpage are silently unmapped from EPT while their M2P entries remain populated.

### Preconditions under Qubes defaults and unknowns
- **Unreachable under Qubes defaults:** Both paths that can set `p2m_access_n`, `p2m_access_n2rwx`, or `p2m_access_x` are disabled under Qubes defaults and cannot be enabled by a guest or stubdom:
  - `XENMEM_access_op` (`xen/common/mem_access.c:55`) returns `-ENODEV` unless `vm_event_check_ring(d->vm_event_monitor)` is active, which requires dom0-only `XEN_DOMCTL_vm_event_op` (`xen/common/vm_event.c:700-708`).
  - `altp2m` is disabled by default (`libxl_create.c:485-492`, `qubes-core-admin/templates/libvirt/xen.xml` never enables it), and enabling `HVM_PARAM_ALTP2M` requires dom0 (`xsm_hvm_param_altp2mhvm` uses `XSM_PRIV`, `xen/include/xsm/dummy.h:555-558`).
  - Furthermore, `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"` (`qubes-vmm-xen/config:105`) keeps `exec_sp` enabled by default in Qubes.
- **What could not be established by source review alone:** None; non-reachability under Qubes defaults is established directly from config and XSM checks.

### Decisive observation for a lab test
On an Intel EPT domain with `vm_event_monitor` or `altp2m` enabled by dom0, set `default_access` to `p2m_access_n` (or `p2m_access_n2rwx`), populate a 2 MiB superpage, and observe (1) `ept_get_entry` returning `INVALID_MFN` / `p2m_mmio_dm` for any 4K GFN inside that 2 MiB range, and (2) a 4K `ept_set_entry` on one GFN inside that range overwriting the L2 superpage with an empty L1 table so the other 511 GFNs become `p2m_invalid`.

### Duplicate search
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `git log -L 330,364:xen/arch/x86/mm/p2m-ept.c` shows last touch `c80878c320`; `1104288186ee` (XSA-328) converted `if ( is_epte_superpage(&e) )` to `else if ( is_epte_superpage(&e) )`, preserving the ordering where `!is_epte_present(&e)` precedes `is_epte_superpage(&e)`. Still unfixed in `119f9b8f47`.
- **`xsa-history.tsv`:** `XSA-328` touched these exact lines (`1104288186ee`) without addressing non-present superpages.
- **Tracker (`/srv/qubes-lab/tracker`) and `docs/submissions.md`:** Zero matches.

### Comparison with `r43`
Present identically in `r43` (`xen/arch/x86/mm/p2m-ept.c:332-354`).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/mm/p2m-ept.c:ept_next_level -k 10` and `xenidx.py query --tree r44 "check page table entry present flag before superpage flag and overwrite with middle table" -k 10`:
  - `xen/arch/x86/mm/p2m-pt.c:p2m_next_level` (`214-313`, `similar` rank 2, score `0.8715`): checks `if ( !flags )` (all flags zero, `:238`) before `else if ( flags & _PAGE_PSE )` (`:253`), so a non-present superpage still has `_PAGE_PSE` set and takes the split path — not affected.
  - `xen/arch/x86/mm/hap/nested_ept.c:nept_walk_tables` (`139-208`, `similar` rank 6, score `0.7982`): emulates architectural Intel EPT walk where `r=w=x=0` is an EPT violation before checking `sp` — architecturally correct.

### Optional features, modes, and parameters
- **`vm_event_monitor` (`XEN_DOMCTL_vm_event_op`):** Off by default (`qubes-core-admin` never enables it); dom0-only (`xsm_domctl`), guest/stubdom cannot enable.
- **`altp2m`:** Compiled in (`CONFIG_ALTP2M` default `y`), disabled at runtime by default (`tools/libs/light/libxl_create.c:485-492`, absent from `qubes-core-admin/templates/libvirt/xen.xml`); dom0-only (`XSM_PRIV`), guest/stubdom cannot enable.
- **`ept=exec-sp`:** Enabled by default in Qubes (`qubes-vmm-xen/config:105`: `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`). Guest cannot change.

### Ratings
- `defect: high` — Real logic defect in `ept_next_level` that misreports non-present superpages as MMIO holes on reads and silently wipes 511 subpages on 4K writes.
- `trigger under Qubes defaults: low` — Unreachable under Qubes OS defaults because both `vm_event_monitor` and `altp2m` are disabled and dom0-only.

---

## LEAD X44-0120-05 | xen/arch/x86/mm/p2m-ept.c:159 | ept_p2m_type_to_flags sets entry->pw for p2m_access_r_pw without checking entry->w

### Entry point and call chain
1. `do_memory_op(XENMEM_access_op, ...)` (`xen/common/mem_access.c:32-110`) or `do_hvm_op(HVMOP_altp2m, ...)` (`xen/arch/x86/hvm/hvm.c:4557,5175`) -> `p2m_set_mem_access` (`xen/arch/x86/mm/mem_access.c:302-360`) -> `set_mem_access` (`mem_access.c:275-298`) -> `p2m->set_entry` = `ept_set_entry` (`p2m-ept.c:795-1005`, `:931`) -> `ept_p2m_type_to_flags` (`p2m-ept.c:69-191`, specifically `:152-163`).

### What the attacker controls and what goes wrong
In a non-default configuration with `vm_event_monitor` or `altp2m` enabled (e.g. altp2m mixed mode allowing the guest, or altp2m external mode / `XENMEM_access_op` allowing the device model), the caller applies `XENMEM_access_r_pw` (`p2m_access_r_pw`) to a GFN backed by a read-only p2m type (`p2m_grant_map_ro`, `p2m_ram_ro`, `p2m_ram_shared`, read-only `p2m_mmio_direct` in `mmio_ro_ranges`, or write-intercepted `p2m_ioreq_server`).

`ept_p2m_type_to_flags` (`xen/arch/x86/mm/p2m-ept.c:151-164`) sets `entry->pw` unconditionally without checking whether the p2m type permitted writes (`entry->w`):
```c
    /* Then restrict with access permissions */
    entry->pw = 0;
    switch ( entry->access )
    {
        case p2m_access_n:
        case p2m_access_n2rwx:
            entry->r = entry->w = entry->x = 0;
            break;
        case p2m_access_r_pw:
            entry->pw = !!cpu_has_vmx_ept_paging_write;
            fallthrough;
        case p2m_access_r:
            entry->w = entry->x = 0;
            break;
```
Consequences:
- **Hardware paging-write bit set on read-only p2m types (`shown`):** After lines 83-149 set `entry->w = 0` for `p2m_grant_map_ro`, `p2m_ram_ro`, `p2m_ram_shared`, RO `p2m_mmio_direct`, and write-intercepted `p2m_ioreq_server` (and `r=w=x=0` for `p2m_invalid`/`p2m_mmio_dm`/`p2m_populate_on_demand`), line 160 sets `entry->pw = 1` on any CPU advertising `cpu_has_vmx_ept_paging_write`, violating the invariant that `p2m_access_t` may only restrict `sa_p2mt` permissions.
- **Guest page-table walks can write A/D bits to read-only foreign/grant/MMIO pages (`inferred`):** On Intel CPUs supporting EPT paging-write, pointing a guest page-table walk through that GFN lets the CPU write accessed/dirty bits into a read-only granted page from another domain or into read-only MMIO.

### Preconditions under Qubes defaults and unknowns
- **Unreachable under Qubes defaults:** Requires either `vm_event_monitor` (dom0-only `XEN_DOMCTL_vm_event_op`) or `altp2m` (disabled by default in `libxl_create.c:485-492` and `qubes-core-admin`, dom0-only `XSM_PRIV`), plus an Intel CPU with `cpu_has_vmx_ept_paging_write`. Neither a guest nor a stubdom can enable `vm_event_monitor` or `altp2m`.
- **What could not be established by source review alone:** None; non-reachability under Qubes defaults is established directly from config and XSM checks.

### Decisive observation for a lab test
On an Intel CPU advertising EPT paging-write (`cpu_has_vmx_ept_paging_write`), with `altp2m` or `vm_event_monitor` enabled by dom0, apply `XENMEM_access_r_pw` to a GFN backed by `p2m_grant_map_ro` or `p2m_ram_ro` and observe bit 58 (`pw`) set to `1` in the resulting EPT entry (and A/D writes succeeding when the guest uses that GFN as a guest page table).

### Duplicate search
- **Already recorded in our tracker (duplicate of `EXP-U56`):** Documented in `/srv/qubes-lab/tracker/proofs/xenproject__xen__4.22-guest-reachable-source-review/README.md:57`, `source-audit-second-family.txt:56-88`, and `/srv/qubes-lab/runs/completion-20261212/EXP-U56/notes/tracker-note-ept-paging-write.md` (classified as tracker-only, non-Qubes-default).
- **Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`):** `git log -L 150,175:xen/arch/x86/mm/p2m-ept.c` shows the introducing commit `ff10aa9d8f` ("x86: Add Support for Paging-Write Feature", first in Xen 4.20.0); still unfixed in `119f9b8f47`.
- **`xsa-history.tsv` and `docs/submissions.md`:** No XSA or upstream submission.

### Comparison with `r43`
**Not present in `r43`:** Xen 4.19.6 predates `ff10aa9d8f` (`p2m_access_r_pw` and `entry->pw` do not exist in `r43/xen/arch/x86/mm/p2m-ept.c`).

### Variants (`xenidx.py`)
- `xenidx.py similar r44:xen/arch/x86/mm/p2m-ept.c:ept_p2m_type_to_flags -k 10` and `xenidx.py query --tree r44 "convert p2m type and mem_access permissions to page table flags setting paging write on readonly entry" -k 10`:
  - `xen/arch/x86/include/asm/p2m.h:p2m_access_to_iommu_flags` (`976-1002`, `query` rank 8, score `0.7785`): maps `p2m_access_r_pw` to `IOMMUF_readable` only — safe.
  - `xen/arch/x86/include/asm/p2m.h:p2m_get_iommu_flags` (`1007-1036`, `query` rank 6, score `0.7852`): masks out `IOMMUF_writable` for `mmio_ro_ranges` and never grants write on RO types — safe.
  - `xen/arch/x86/mm/p2m-pt.c:p2m_type_to_flags` (`55-98`, `similar` rank 2, score `0.8217`): AMD NPT does not support `mem_access` or paging-write — not applicable.

### Optional features, modes, and parameters
- **`vm_event_monitor`:** Off by default (`qubes-core-admin` never enables it); dom0-only (`xsm_domctl`), guest/stubdom cannot enable.
- **`altp2m`:** Compiled in, disabled at runtime by default (`tools/libs/light/libxl_create.c:485-492`, absent from `qubes-core-admin/templates/libvirt/xen.xml`); dom0-only (`XSM_PRIV`), guest/stubdom cannot enable.
- **Intel EPT paging-write (`cpu_has_vmx_ept_paging_write`):** Hardware CPU feature; guest cannot enable it.

### Ratings
- `defect: high` — Access-restriction switch unconditionally sets hardware paging-write permission without checking whether the underlying p2m type allows writes.
- `trigger under Qubes defaults: low` — Unreachable under Qubes OS defaults because `vm_event_monitor` and `altp2m` are disabled and dom0-only (and requires Intel EPT paging-write hardware).
