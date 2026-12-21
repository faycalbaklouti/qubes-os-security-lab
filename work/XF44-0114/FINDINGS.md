# Findings — X44-0114 (`xen/arch/x86/mm.c:4364-5850`)

## LEAD X44-0114-01 | xen/arch/x86/mm.c:4445 | steal_page unlinks only d->page_list, risking PAGE_LIST_NULL dereference if relinquish_memory moved the page to d->arch.relmem_list

- **Path from caller to the line**
  1. `do_memory_op()` (`xen/common/memory.c:1619`, hypercall `__HYPERVISOR_memory_op`, `cmd == XENMEM_exchange`) -> `memory_exchange()` (`xen/common/memory.c:662`).
  2. `memory_exchange()` resolves `d = rcu_lock_domain_by_any_id(exch.in.domid)` (`xen/common/memory.c:744`), checks `xsm_memory_exchange(XSM_TARGET, d)` (`xen/common/memory.c:751`), does not check `d->is_dying` or hold `domctl_lock`, and calls `steal_page(d, page, MEMF_no_refcount)` (`xen/common/memory.c:815`).
  3. Concurrently, domain teardown runs `domain_kill(d)` (`xen/common/domain.c:1307`) -> `domain_relinquish_resources(d)` (`xen/arch/x86/domain.c:2442`) -> `relinquish_memory(d, &d->page_list, ...)` (`xen/arch/x86/domain.c:2289`).

- **What the caller controls and what goes wrong**
  - The caller supplies `exch.in.domid` (a PV domain `d`) and guest frame numbers in `exch.in.extent_start` selecting `page`.
  - In `steal_page()` (`xen/arch/x86/mm.c:4408-4446`), XSA-287 (`3d4868a481`) moved acquisition of `d->page_alloc_lock` to *after* atomically dropping `page->count_info` to 0 and calling `cleanup_page_mappings(page)`:
    ```c
    /* xen/arch/x86/mm.c:4408-4446 */
    y = page->count_info;
    do {
        x = y;
        if ( (x & (PGC_count_mask|PGC_allocated)) != (2 | PGC_allocated) )
            goto fail_put;
        y = cmpxchg(&page->count_info, x, x & ~(PGC_count_mask|PGC_allocated));
    } while ( y != x );
    ...
    if ( (rc = cleanup_page_mappings(page)) )
    ...
    nrspin_lock(&d->page_alloc_lock);

    BUG_ON(page->u.inuse.type_info & (PGT_count_mask | PGT_locked |
                                      PGT_pinned));
    page->u.inuse.type_info = 0;
    page_set_owner(page, NULL);
    page_list_del(page, &d->page_list);
    ```
  - While `steal_page()` is between line 4413 (where `count_info` count becomes 0) and line 4439 (where `d->page_alloc_lock` is acquired), `relinquish_memory()` (`xen/arch/x86/domain.c:2297-2307`) holds `d->page_alloc_lock`, removes `page` from `d->page_list`, sees `get_page(page, d)` fail because `count_info` count is 0, and moves `page` to `d->arch.relmem_list`:
    ```c
    /* xen/arch/x86/domain.c:2299-2307 */
    while ( (page = page_list_remove_head(list)) )
    {
        /* Grab a reference to the page so it won't disappear from under us. */
        if ( unlikely(!get_page(page, d)) )
        {
            /* Couldn't get a reference -- someone is freeing this page. */
            page_list_add_tail(page, &d->arch.relmem_list);
            continue;
        }
    ```
  - If `relinquish_memory()` then drops `d->page_alloc_lock` on preemption (`hypercall_preempt_check()` at `xen/arch/x86/domain.c:2427-2438`, or `-ERESTART`/`-EINTR` at `domain.c:2341,2384,2410`), `page` remains on `d->arch.relmem_list` (not `d->page_list`).
  - Compare `free_domheap_pages()` (`xen/common/page_alloc.c:2782`), which avoids this exact race by calling `arch_free_heap_page(d, &pg[i])`, defined on x86 (`xen/arch/x86/include/asm/mm.h:646-647`) as:
    ```c
    #define arch_free_heap_page(d, pg) \
        page_list_del2(pg, page_to_list(d, pg), &(d)->arch.relmem_list)
    ```
  - By contrast, `steal_page()` calls single-list `page_list_del(page, &d->page_list)` (`xen/include/xen/mm.h:368-378`).
  - Consequences:
    - `[shown]` When `page` is at the head or tail of `d->arch.relmem_list` (`page->list.prev == PAGE_LIST_NULL` or `page->list.next == PAGE_LIST_NULL`), `__page_list_del_head(page, &d->page_list, next, prev)` returns 0, and `page_list_del()` writes through `pdx_to_page(PAGE_LIST_NULL)` (`frame_table + ~0U` under `!CONFIG_BIGMEM`), causing an out-of-bounds write / hypervisor page fault and host crash.
    - `[inferred]` If `cleanup_page_mappings(page)` fails (`mm.c:4423-4430`) after `relinquish_memory()` moved `page` to `d->arch.relmem_list` and restores `PGC_allocated | 1` without lock, `page` stays on `d->arch.relmem_list` until spliced back to `d->page_list`.

- **Preconditions under Qubes defaults (and what could not be established)**
  - `steal_page()` immediately returns `-EOPNOTSUPP` when `paging_mode_external(d)` is true (`mm.c:4391`), so `d` must be a PV domain (in Qubes, dom0 or a PV64 Linux stubdomain).
  - `domain_kill(d)` calls `domain_pause(d)` (`xen/common/domain.c:1319`) before `domain_relinquish_resources(d)`, so `d` itself cannot execute `gnttab_transfer()` or `memory_exchange()` concurrently with `relinquish_memory(d)`.
  - Under Qubes defaults (`CONFIG_XSM` is not set; dummy policy in `xen/include/xsm/dummy.h:84-100`), `xsm_memory_exchange(XSM_TARGET, d)` permits `current->domain == d`, `current->domain->target == d`, or `is_control_domain(current->domain)`. Because Qubes stubdomains only target HVM domains (`paging_mode_external(d) == true`), no untrusted guest, stubdomain, or driver domain can pass `xsm_memory_exchange(XSM_TARGET, d)` for a dying PV domain `d`.
  - Under Qubes defaults, triggering requires two concurrent dom0 operations on the same PV domain (e.g. `XENMEM_exchange` racing with `XEN_DOMCTL_destroydomain`). Whether any dom0 Qubes toolstack code ever calls `XENMEM_exchange` on a PV stubdomain during teardown was not established from hypervisor source alone.

- **Decisive observation for a lab test**
  - On a debug or instrumented build with two dom0 threads targeting a PV domain (one issuing `XENMEM_exchange` and one issuing `XEN_DOMCTL_destroydomain`), observe `steal_page()` acquiring `d->page_alloc_lock` after `relinquish_memory()` has preempted with the target `page` at the head or tail of `d->arch.relmem_list`; Xen faults in `page_list_del()` dereferencing `pdx_to_page(PAGE_LIST_NULL)` (or with an assertion that `page` is on `d->page_list`), whereas switching `mm.c:4445` to `arch_free_heap_page(d, page)` (`page_list_del2`) unlinks cleanly without faulting.

- **Duplicate search**
  - Newest upstream tree (`/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`): `xen/arch/x86/mm.c:4468` still has `page_list_del(page, &d->page_list);` unchanged. Last touches in `git log -L :steal_page:xen/arch/x86/mm.c`: `3696a9f27d` (nrspin_lock), `0537d246f8` (`is_special_page`), `c793d13944` (`PGC_extra`), `f190e634da` (remove `donate_page`), `fe21b78ef9` (`cleanup_page_mappings`), `3d4868a481` (XSA-287).
  - `xsa-history.tsv`: lists `-` for `xen/arch/x86/mm.c`; XSA-287 (`3d4868a481`) originally refactored `steal_page()` and introduced this gap.
  - Tracker (`/srv/qubes-lab/tracker`): grep for `steal_page` matched only `xsa-table` entries for XSA-287 and a `gnttab_transfer` note in `v10-xen-kernel-tcb-verdict.json`; this `page_list_del` vs `relmem_list` bug is not recorded in the tracker.

- **Comparison with r43**
  - `trees/r43/xen/arch/x86/mm.c:4386-4470` is byte-for-byte identical to `r44` (`mm.c:4383-4467`). Same bug is present in `r43`.

- **Variants**
  - `xenidx.py similar r44:xen/arch/x86/mm.c:steal_page -k 10`: checked `free_domheap_pages` (`xen/common/page_alloc.c:2782` — uses `arch_free_heap_page`, safe), `free_domstatic_page` (`xen/common/page_alloc.c:2994` — uses `arch_free_heap_page`, safe), `put_page` (`xen/arch/x86/mm.c:2517` — calls `free_domheap_page`, safe).
  - `xenidx.py query --tree r44 "page_list_del removing page from domain page_list without relmem_list" -k 10` plus grep of all `page_list_del(..., &d->page_list)` calls: checked `p2m_pod_cache_add` (`xen/arch/x86/mm/p2m-pod.c:89` — holds `pod_lock`, PoD cache is emptied under `pod_lock` before `relinquish_memory`), `mem_sharing.c:727` (`CONFIG_MEM_SHARING` disabled). No other vulnerable variant found.

- **Optional features / modes / parameters and Qubes defaults**
  - PV64 stubdomains: enabled by default for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:196-202` (`linux-stubdom` defaults `True`), targeting HVM domains only; guests cannot change their `virt_mode` or assign a stubdomain to a PV domain.
  - `CONFIG_XSM`: disabled in Qubes `xen/.config` (`# CONFIG_XSM is not set`); guests cannot change it.
  - `opt_grant_transfer`: defaults `true` when `CONFIG_PV=y` (`xen/common/grant_table.c:192`), only acts on `current->domain` so cannot trigger during `domain_kill` after `domain_pause`.

- **Ratings**
  - `defect: high` — clear mismatch with `free_domheap_pages()` (`arch_free_heap_page`/`page_list_del2`) introduced by XSA-287 (`3d4868a481`), causing a `PAGE_LIST_NULL` OOB write / hypervisor crash if `relinquish_memory()` preempts while holding `page` on `d->arch.relmem_list`.
  - `trigger under Qubes defaults: low` — dom0-only under Qubes defaults (no untrusted domain can pass `xsm_memory_exchange(XSM_TARGET, d)` on a dying PV domain while `d` is paused in `domain_kill`); non-security upstream Xen reliability bug unless an external XSM policy grants `XENMEM_exchange` to an untrusted domain targeting a PV domain.

---

## LEAD X44-0114-02 | xen/arch/x86/mm.c:4724 | get_mfn_from_pfn leaks p2m write lock on INVALID_MFN and RCU domain lock on early returns (Qubes patch 1200, duplicate of tracker C-02)

- **Path from caller to the line**
  1. `do_memory_op()` (`xen/common/memory.c:2030`, hypercall `__HYPERVISOR_memory_op`, `cmd == XENMEM_get_mfn_from_pfn` = 29) -> `arch_memory_op()` (`xen/arch/x86/mm.c:4757,4972-4973`).
  2. `arch_memory_op()` dispatches `case XENMEM_get_mfn_from_pfn:` -> `get_mfn_from_pfn(guest_handle_cast(arg, xen_get_mfn_from_pfn_t))` (`xen/arch/x86/mm.c:4702`).
  3. Line 4712 checks `if ( !is_hardware_domain(current->domain) ) return -EPERM;`, so only dom0 (or a dom0 service acting on guest-supplied PFNs, such as experimental Intel GVT-g `xengt`) proceeds past line 4712.

- **What the caller controls and what goes wrong**
  - Caller supplies `struct xen_get_mfn_from_pfn` (`domid`, `nr_pfns`, `pfn_list` containing `nr_pfns` guest PFNs).
  - Code in `xen/arch/x86/mm.c:4718-4755` (added by Qubes out-of-tree patch `1200-hypercall-XENMEM_get_mfn_from_pfn.patch`):
    ```c
    /* xen/arch/x86/mm.c:4718-4755 */
    d = rcu_lock_domain_by_any_id(cmd_info.domid);
    if ( d == NULL )
        return -ESRCH;

    /* sanity check for security */
    if (cmd_info.nr_pfns > 2048 )
        return -ENOMEM;

    pfns = xmalloc_array(xen_pfn_t, cmd_info.nr_pfns);
    if (pfns == NULL)
        return -ENOMEM;
    ...
    p2m = p2m_get_hostp2m(d);
    for(i=0; i < cmd_info.nr_pfns; i++){
        pfn = pfns[i];
        pfns[i] = mfn_x(get_gfn_query(d, pfn, &t));
            if(pfns[i] == mfn_x(INVALID_MFN)){
                rc = -EINVAL;
                goto out;
            }
            put_gfn(d, pfn);
    }
    ```
  - Defect 1 (RCU lock leak): `rcu_lock_domain_by_any_id()` at line 4718 increments the RCU read-lock / preemption count, but the early returns at line 4724 (`cmd_info.nr_pfns > 2048`) and line 4728 (`pfns == NULL`) return `-ENOMEM` directly without jumping to `out:` (`rcu_unlock_domain(d)`).
  - Defect 2 (P2M write lock leak): for any translated (HVM/PVH) domain `d`, `get_gfn_query(d, pfn, &t)` (`xen/arch/x86/include/asm/p2m.h:510,505,497,481`) calls `p2m_get_gfn_type_access(..., locked=true)` (`xen/arch/x86/mm/p2m.c:306`), which unconditionally acquires `gfn_lock(p2m, gfn, 0)` = `p2m_lock(p2m)` (`xen/arch/x86/mm/mm-locks.h:331`) *before* looking up the entry and *never* releases it on `INVALID_MFN`. When `pfns[i] == mfn_x(INVALID_MFN)` (for any unmapped, hole, or invalid GFN), line 4741 jumps to `out:` without calling `put_gfn(d, pfn)` at line 4743.
  - Consequences:
    - `[shown]` Any call targeting a translated domain `d` with a single unmapped/invalid PFN returns `-EINVAL` while leaving `d`'s host P2M write lock permanently held by the executing pCPU, deadlocking subsequent P2M operations on `d` (including vCPU page faults and domain teardown) and causing lock-level/preempt-count corruption on that pCPU.
    - `[shown]` Any call with `cmd_info.nr_pfns > 2048` (or `xmalloc_array` OOM) for a valid `domid` returns `-ENOMEM` while leaving `rcu_read_lock` held (`preempt_count` leaked), breaking RCU quiescent states and triggering preemption-count assertions / host hang.

- **Preconditions under Qubes defaults (and what could not be established)**
  - Gated by `if ( !is_hardware_domain(current->domain) ) return -EPERM;` (`mm.c:4712`), so no HVM/PVH qube, PV64 stubdomain, or driver domain (`sys-net`/`sys-usb`) can invoke it directly.
  - In Qubes OS, `1200-hypercall-XENMEM_get_mfn_from_pfn.patch` and `1202-libxl-Add-partially-Intel-GVT-g-support-xengt-device.patch` exist for experimental Intel GVT-g (`xengt`) mediated passthrough, which is disabled by default (`domcreate_vgt_instance` only runs if `xengt` / `vgt` is explicitly configured and `/sys/kernel/vgt/control/create_vgt_instance` exists). No default dom0 Qubes service was found calling `XENMEM_get_mfn_from_pfn` across `/srv/qubes-lab/repos/`.
  - If a dom0 GVT-g mediator were enabled and passed guest-supplied PFNs into `XENMEM_get_mfn_from_pfn`, an unprivileged HVM guest supplying an unmapped GFN would trigger the P2M lock deadlock in Xen.

- **Decisive observation for a lab test**
  - From dom0, invoking `XENMEM_get_mfn_from_pfn` on a running HVM/PVH test domain with one unmapped GFN (e.g. `0xfffff`) returns `-EINVAL` and immediately wedges the target domain and any subsequent P2M access on other pCPUs (or triggers `check_lock` / `in_atomic` warnings); invoking it with `nr_pfns = 2049` on a valid `domid` returns `-ENOMEM` with a leaked `rcu_read_lock` / `preempt_count` imbalance.

- **Duplicate search**
  - Newest upstream Xen (`/srv/qubes-lab/repos/xen`): `XENMEM_get_mfn_from_pfn` is not in upstream Xen; it is Qubes patch `1200-hypercall-XENMEM_get_mfn_from_pfn.patch` in `qubes-vmm-xen` (still unfixed on `qubes-vmm-xen` `main` at `735109b` "Update to 4.22").
  - `xsa-history.tsv`: `-` for `xen/arch/x86/mm.c`.
  - Tracker (`/srv/qubes-lab/tracker`): **duplicate of tracker C-02**, already documented in `audit/tcb/xen-4.19-hypervisor-and-qubes-patches.md:33,172` and `advisories/02-outside-threat-model-worth-fixing/08-LOW-xen-hypervisor-and-toolstack-fixes.md:131`.

- **Comparison with r43**
  - `trees/r43/xen/arch/x86/mm.c:4705-4758` is byte-for-byte identical to `r44` (`mm.c:4702-4755`). Same bug is present in `r43`.

- **Variants**
  - `xenidx.py similar r44:xen/arch/x86/mm.c:get_mfn_from_pfn -k 10`: checked `dbg_hvm_va2mfn` (`xen/arch/x86/gdbsx.c:41-49` — explicitly calls `put_gfn()` when `mfn == INVALID_MFN`), `map_domain_gfn` (`xen/arch/x86/mm/guest_walk.c:547-576` — uses `p2m_get_page_from_gfn` which unlocks internally), `xen_map_to_mfn` (`mm.c:5387-5440` — clean).
  - `xenidx.py query --tree r44 "get_gfn_query returning INVALID_MFN without calling put_gfn or rcu_unlock_domain" -k 10`: checked `p2m_get_gfn_type_access` (`p2m.c:295-337`) and `get_gfn_query_unlocked` (`p2m.h:541-548`). No additional leaked-`put_gfn` variant found in those hits.

- **Optional features / modes / parameters and Qubes defaults**
  - Intel GVT-g (`xengt` / `vgt`): experimental, disabled by default; requires explicit libxl `vgt` configuration (`qubes-vmm-xen/1202-libxl-Add-partially-Intel-GVT-g-support-xengt-device.patch`) and a dom0 kernel with `/sys/kernel/vgt/control/create_vgt_instance`. Guests cannot enable it.
  - `XENMEM_get_mfn_from_pfn`: compiled into Qubes Xen unconditionally via patch `1200`, restricted to `is_hardware_domain(current->domain)` (dom0 only); guests cannot bypass this check.

- **Ratings**
  - `defect: high` — guaranteed P2M write-lock leak on `INVALID_MFN` and RCU read-lock leak on `nr_pfns > 2048` / OOM.
  - `trigger under Qubes defaults: low` — dom0-only (`!is_hardware_domain` returns `-EPERM`) with no default caller in Qubes OS (only reachable by an untrusted guest if non-default experimental GVT-g `xengt` is enabled; already tracked as `C-02`).
