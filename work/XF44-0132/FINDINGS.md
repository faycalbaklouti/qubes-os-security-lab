# Findings — X44-0132 (`xen/common/memory.c:1-1400`)

## Check of `scope.tsv` Reachability Note Against Code

`scope.tsv` states for `xen/common/memory.c` (class `G`):
> `memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`

Checking that note against `xen/common/memory.c:1-1400` and its callers in `r44` found four inaccuracies:
1. **PoD reachability when unconfigured:** `populate_physmap` (`xen/common/memory.c:280-290`) does not check whether PoD was configured on target domain `d` (`p2m_pod_active(d)` / `p2m->pod.count` is never tested). Any stub domain (`curr_d != d`, passing `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)`) reaches `guest_physmap_mark_populate_on_demand()` on any HVM target qube without PCI/IO passthrough even when PoD is not configured (`LEAD X44-0132-02`). Likewise, `decrease_reservation` (`xen/common/memory.c:604-606`) unconditionally calls `p2m_pod_decrease_reservation()` for every HVM domain.
2. **`XENMEM_acquire_resource` reachability:** `ioreq_server_max_frames`, `resource_max_frames`, `acquire_ioreq_server`, and `_acquire_resource` (`xen/common/memory.c:1273-1347, 1379-1400`) are gated by `xsm_domain_resource_map(XSM_DM_PRIV, d)` (`xen/common/memory.c:1437`), so under Qubes defaults they are reachable only by a device-model stub domain targeting its HVM qube (not by ordinary HVM/PVH qubes), while `acquire_vmtrace_buf` (`xen/common/memory.c:1350-1371`) is unreachable because `d->vmtrace_size` is `0` under Qubes defaults (`xen/common/memory.c:1306, 1444`).
3. **`XENMEM_exchange` reachability on x86:** Although any domain can enter `memory_exchange` (`xen/common/memory.c:662-814`), `steal_page` (`xen/arch/x86/mm.c:4391`) returns `-EOPNOTSUPP` when `paging_mode_external(d)` is true (all HVM and PVH qubes). Thus lines 816-952 of `memory_exchange` are reachable under Qubes defaults only from a PV64 stub domain targeting itself (`d == curr_d`), not from HVM or PVH qubes.
4. **`XENMEM_reserved_device_memory_map` reachability:** Although declared under `#if defined(__XEN__) || defined(__XEN_TOOLS__)` (`xen/include/public/memory.h:585-614`) for toolstack use, `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1995-2020`, `xen/common/compat/memory.c:382-408`) has no `xsm_*` or privilege check, making `get_reserved_device_memory` (`xen/common/memory.c:1227-1254`) reachable by every qube, stub domain, and driver domain (`LEAD X44-0132-08`).

---

## LEAD X44-0132-01 | xen/common/memory.c:354 | populate_physmap skips scrubbing and assign_page on stashed allocation after creation_finished flip

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_populate_physmap, arg)` -> `hvm_memory_op` / PV hypercall table -> `do_memory_op` (`xen/common/memory.c:1563-1614`, passing `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` at `1592`) -> `populate_physmap` (`xen/common/memory.c:229-427`) -> `stash_allocation` (`xen/common/memory.c:170-189`, called at `387`) and `get_stashed_allocation` (`xen/common/memory.c:191-227`, called at `354`), racing with `do_domctl(XEN_DOMCTL_unpausedomain)` -> `domain_unpause_by_systemcontroller` (`xen/common/domain.c:1721-1736`).
- **What the attacker controls and what goes wrong:**
  - A device-model stub domain `curr_d` controls `reservation.domid` (its target HVM domain `d`), `extent_order` (up to `max_order(curr_d) == 9`, 512 pages), `nr_extents`, and `extent_list` (`gpfn`). While `d` is still in initial creation (`d->creation_finished == false`), the stub domain is already unpaused and running (`tools/libs/light/libxl_dm.c:2148-2155`).
  - Quoted code (`xen/common/memory.c:246-265, 345-410`):
    ```c
    if ( unlikely(!d->creation_finished) )
    {
        a->memflags |= MEMF_no_tlbflush;
        a->memflags |= MEMF_no_icache_flush;
    }
    ...
                unsigned int scrub_start = 0;
                unsigned int memflags =
                    a->memflags | (d->creation_finished ? 0
                                                        : (MEMF_no_scrub |
                                                           MEMF_keep_scrub));
                nodeid_t node =
                    (a->memflags & MEMF_exact_node) ? MEMF_get_node(a->memflags)
                                                    : NUMA_NO_NODE;

                page = get_stashed_allocation(d, a->extent_order, node,
                                              &scrub_start);

                if ( !page )
                    page = alloc_domheap_pages(d, a->extent_order, memflags);
    ...
                if ( memflags & MEMF_no_scrub )
                {
                    unsigned int dirty_cnt = 0;

                    /* Check if there's anything to scrub. */
                    for ( j = scrub_start; j < (1U << a->extent_order); j++ )
                    {
                        if ( !test_and_clear_bit(_PGC_need_scrub,
                                                 &page[j].count_info) )
                            continue;

                        scrub_one_page(&page[j], true);

                        if ( (j + 1) != (1U << a->extent_order) &&
                             !(++dirty_cnt & 0xff) &&
                             hypercall_preempt_check() )
                        {
                            a->preempted = 1;
                            stash_allocation(d, page, a->extent_order, j + 1);
                            goto out;
                        }
                    }

                    if ( assign_page(page, a->extent_order, d, memflags) )
                    {
                        free_domheap_pages(page, a->extent_order);
                        goto out;
                    }
                }
    ...
                mfn = page_to_mfn(page);
            }

            if ( guest_physmap_add_page(d, _gfn(gpfn), mfn, a->extent_order) )
                goto out;
    ```
  - Concurrent unpause in `domain_unpause_by_systemcontroller` (`xen/common/domain.c:1721-1736`):
    ```c
    if ( new == 0 && !d->creation_finished )
    {
        if ( d->pending_scrub )
        {
            ...
            return -EBUSY;
        }
        d->creation_finished = true;
        arch_domain_creation_finished(d);
    }
    domain_unpause(d);
    ```
  - When `alloc_domheap_pages` runs with `MEMF_no_scrub | MEMF_keep_scrub`, `xen/common/page_alloc.c:2730` skips `assign_page()`, returning pages with `page_get_owner(&page[j]) == NULL`, `count_info` lacking `PGC_allocated` (with `_PGC_need_scrub` still set on unscrubbed pages), and `d->tot_pages` / `d->page_list` untouched. Neither `domain.c:1721-1732` nor `memory.c:246, 347` synchronizes `d->creation_finished` under `d->page_alloc_lock`, and `stash_allocation` (`memory.c:170-189`) does not check `d->creation_finished`.
  - If `domain.c:1723` reads `d->pending_scrub == NULL` while `populate_physmap` is inside the scrubbing loop (`374-385`) and sets `d->creation_finished = true`, and `populate_physmap` then preempts at line 384 and calls `stash_allocation(d, page, a->extent_order, j + 1)`, the resumed continuation computes `memflags` at line 347 without `MEMF_no_scrub`, retrieves the stashed `page` at line 354, skips `alloc_domheap_pages` at line 357, and skips the `if ( memflags & MEMF_no_scrub )` block at lines 369-397.
  - Consequences:
    - `shown`: Pages `page[scrub_start .. (1U << a->extent_order) - 1]` retain `_PGC_need_scrub` without `scrub_one_page` running and are mapped read-write into running guest `d`'s P2M by `guest_physmap_add_page` at line 409, exposing unscrubbed domheap RAM contents from prior domains to `d`.
    - `shown`: `assign_page(page, a->extent_order, d, memflags)` at line 392 is skipped, so all `1U << a->extent_order` pages mapped into `d`'s P2M have `owner == NULL`, `count_info` without `PGC_allocated` (`refcount == 0`), are absent from `d->page_list`, and are not counted in `d->tot_pages` or checked against `d->max_pages`.
    - `shown`: Separately, at lines 246-265, if `populate_physmap` enters while `!d->creation_finished` and `d` is unpaused while the loop over `a->nr_extents` is still executing, `a->memflags` retains `MEMF_no_tlbflush | MEMF_no_icache_flush` across subsequent extents, inserting newly allocated pages into running guest `d`'s P2M at line 409 before `filtered_flush_tlb_mask` (`421`) and `invalidate_icache` (`424`) run at `out:`.
    - `inferred`: Subsequent P2M removal, grant/foreign mapping attempts, or domain teardown on unowned `p2m_ram_rw` pages with `_PGC_need_scrub` set and `count_info == 0` either leak the pages permanently (`relinquish_memory` walks `d->page_list`) or hit page-state invariant failures.
- **Preconditions under Qubes defaults:**
  - Compromised PV64 Linux stub domain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube's `*-dm`) issuing `XENMEM_populate_physmap` with `extent_order = 9` (>256 dirty pages in the domheap buddy block so `!(++dirty_cnt & 0xff) && hypercall_preempt_check()` triggers) concurrently with dom0 `libxl` unpausing target HVM domain `d` at end of domain startup. Exact width of the timing window under realistic domheap dirty-page availability was not measured (source review only).
- **Decisive observation for a lab test:**
  - In a non-exploit lab test (e.g. instrumenting or delaying the scrub loop before `stash_allocation` while dom0 unpauses `d`), observe that `d->pending_scrub` becomes non-NULL with `d->creation_finished == true`, and on continuation `guest_physmap_add_page` inserts an MFN whose `mfn_to_page(mfn)->count_info` lacks `PGC_allocated` (and retains `PGC_need_scrub` on `j >= 256`) and whose `page_get_owner(page)` is `NULL`.
- **Duplicate search:**
  - `git log -L 344,400:xen/common/memory.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): introduced by `83a784a15b` (`xen/mm: allow deferred scrub of physmap populate allocated pages`) and `3652268543` (`xen/mm: do not assign pages to a domain until they are scrubbed`). Post-4.22.0 commit `ed7e656e6c` (XSA-511) removed `MEMF_no_tlbflush` from `populate_physmap`, leaving `MEMF_no_icache_flush` and the `get_stashed_allocation` scrub/`assign_page` bypass unfixed at `dev-qubes` HEAD.
  - `xsa-history.tsv`: XSA-511 (`ed7e656e6c18`) addressed TLB flushes ahead of page scrubbing; no XSA covers the `creation_finished` / `get_stashed_allocation` race.
  - Tracker grep (`/srv/qubes-lab/tracker`) for `populate_physmap`, `get_stashed_allocation`, `stash_allocation`, `pending_scrub`: no match for this defect.
- **Other tree (`r43`):**
  - `trees/r43/xen/common/memory.c` (Xen 4.19.6) does **not** contain `stash_allocation` or `get_stashed_allocation` (it calls `alloc_domheap_pages(d, a->extent_order, a->memflags)` directly at `r43:274`). `r43` does contain the `if ( unlikely(!d->creation_finished) )` `MEMF_no_tlbflush | MEMF_no_icache_flush` block (`r43:169-188`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:populate_physmap` and `xenidx.py query --tree r44 "deferred page scrubbing stashed allocation before domain creation finished"`: checked `stash_allocation` (`memory.c:170`), `get_stashed_allocation` (`memory.c:191`), `domain_pending_scrub_free` (`domain.c:636`), `pvh_populate_memory_range` (`arch/x86/hvm/dom0_build.c:90`, dom0 boot only), and `alloc_domheap_pages` (`page_alloc.c:2674`). `populate_physmap` is the sole user of `MEMF_keep_scrub` and `pending_scrub`.
- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_DOMU_MAX_ORDER`: `9` (512 pages, `xen/arch/x86/include/asm/config.h:18`), not guest-modifiable (`memop-max-order` boot param unset by default).
  - `# CONFIG_XSM is not set` (`trees/r44/xen/.config`): dummy XSM (`xen/include/xsm/dummy.h:90-95`) allows `curr_d->target == d` for `XSM_TARGET`.
  - Linux stub domain for HVM qubes: enabled by default (`qubes-core-admin/qubes/vm/qubesvm.py:2512`, `linux-stubdom` default `True`; unpaused before target HVM domain in `tools/libs/light/libxl_dm.c:2148-2155`). Guest cannot change stubdom mode.
- **Ratings:**
  - `defect: high` — `get_stashed_allocation` returns an unowned, partially unscrubbed `MEMF_keep_scrub` allocation when `d->creation_finished` has flipped to `true`, bypassing both `scrub_one_page` and `assign_page` before mapping the pages RW into `d`'s P2M.
  - `trigger under Qubes defaults: medium` — requires a compromised HVM stub domain to hit the race window between `domain.c:1723` (`if ( d->pending_scrub )`) and `memory.c:387` (`stash_allocation`) during target HVM domain startup when >=256 dirty pages exist in an order-9 buddy block.

---

## LEAD X44-0132-02 | xen/common/memory.c:242 | populate_physmap permits stub domain MAX_ORDER unaligned PoD call causing 262144 unpreempted P2M updates

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_populate_physmap, arg)` with `mem_flags = XENMEMF_populate_on_demand` -> `do_memory_op` (`xen/common/memory.c:1588-1614`, setting `MEMF_populate_on_demand` at `1590` and passing `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` at `1592`) -> `populate_physmap` (`xen/common/memory.c:242-244, 280-290`) -> `guest_physmap_mark_populate_on_demand` (`xen/arch/x86/mm/p2m-pod.c:1395-1416`).
- **What the attacker controls and what goes wrong:**
  - A stub domain `curr_d` supplies `domid = d` (its HVM target, so `d != curr_d`), `mem_flags = XENMEMF_populate_on_demand`, `extent_order = 18` (`MAX_ORDER`), and an odd `gpfn` (e.g. `0x100001`).
  - Quoted code (`xen/common/memory.c:242-244, 280-290`):
    ```c
    if ( a->extent_order > (a->memflags & MEMF_populate_on_demand ? MAX_ORDER :
                            max_order(curr_d)) )
        return;
    ...
        if ( a->memflags & MEMF_populate_on_demand )
        {
            /* Disallow populating PoD pages on oneself. */
            if ( d == curr_d )
                goto out;

            if ( is_hvm_domain(d) &&
                 guest_physmap_mark_populate_on_demand(d, gpfn,
                                                       a->extent_order) < 0 )
                goto out;
        }
    ```
  - And `xen/arch/x86/mm/p2m-pod.c:1398-1413`:
    ```c
    unsigned long left = 1UL << order;
    unsigned int chunk_order = ffsl(gfn | left) - 1;
    ...
    do {
        rc = mark_populate_on_demand(d, gfn, chunk_order);

        left -= 1UL << chunk_order;
        gfn += 1UL << chunk_order;
    } while ( !rc && left );
    ```
  - `populate_physmap` lifts the `max_order(curr_d)` (`9`) cap to `MAX_ORDER` (`18`, 262,144 pages = 1 GiB) for any caller setting `XENMEMF_populate_on_demand`, without requiring `is_control_domain(curr_d)` and without checking whether PoD is enabled on `d`. Because `d != curr_d` for a stub domain targeting its HVM qube, line 283 does not reject it. When `gpfn` is odd, `chunk_order` is computed once as `0`, and `guest_physmap_mark_populate_on_demand` runs 262,144 iterations of `mark_populate_on_demand` (each taking `gfn_lock` and `pod_lock`, updating EPT, and invalidating TLB/mapcache) in a single extent without calling `hypercall_preempt_check()`.
  - Consequences:
    - `shown`: Unpreempted 262,144-iteration P2M modification loop per extent from an unprivileged stub domain, plus insertion of unbacked PoD entries into a non-PoD HVM target domain (which crash `d` on access when `p2m->pod.count == 0`).
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain targeting a non-passthrough HVM qube (`!has_arch_pdevs(d) && !has_arch_io_resources(d)` at `p2m-pod.c:1405`; HVM qubes with PCI passthrough such as `sys-net` and `sys-usb` return `-ENOTEMPTY` at `p2m-pod.c:1406`). Target HVM qube must have sufficient HAP paging pool memory (~4 MiB for 512 new L1 EPT pages on first pass, satisfied on >=2-4 GiB HVM qubes).
- **Decisive observation for a lab test:**
  - Measure hypercall latency of a single `XENMEM_populate_physmap` extent (`nr_extents = 1`, `extent_order = 18`, `mem_flags = XENMEMF_populate_on_demand`, `gpfn = 0x100001`) issued from a non-control stub domain (`curr_d->target == d`) against a non-PCI HVM domain `d`, observing successful return (`rc == 1`) and tens of milliseconds of unpreempted ring-0 execution per extent.
- **Duplicate search:**
  - Known in tracker: `proofs/xenproject__xen__pod-order-and-chunk/README.md` (`EXP-U4-04`, rated `[bug:low]` after measuring ~51-59 ms per extent on release builds, below Xen's 5 s watchdog).
  - `git log -L 240,292:xen/common/memory.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): still unfixed at `dev-qubes` HEAD.
  - `xsa-history.tsv`: XSA-31 (`8f5a6d979097`) and XSA-158 (`4a578b316eb9`) tightened `max_order` in memops but intentionally left the `MEMF_populate_on_demand ? MAX_ORDER` exception assuming `d == curr_d` was sufficient to block untrusted callers.
- **Other tree (`r43`):**
  - `trees/r43/xen/common/memory.c:165-217` has the identical code (`MEMF_populate_on_demand ? MAX_ORDER : max_order(curr_d)` and `if ( d == curr_d ) goto out;`).
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:populate_physmap` and `xenidx.py query --tree r44 "populate on demand extent order MAX_ORDER loop without preemption"`: checked `increase_reservation` (`memory.c:126`), `decrease_reservation` (`memory.c:573`, which caps `a->extent_order <= max_order(current->domain)` before calling `p2m_pod_decrease_reservation`), and `memory_exchange` (`memory.c:679`). Only `populate_physmap` bypasses `max_order(curr_d)`.
- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_PAGEALLOC_MAX_ORDER`: `18` (`MAX_ORDER = 18` on x86 release builds, `xen/include/xen/mm.h` / `xen/arch/x86/Kconfig`), not guest-modifiable.
  - Non-PCI HVM qubes (e.g. standalone HVM or Windows/ISO HVM qubes): run with `stubdom-linux` (`qubes-core-admin/qubes/vm/qubesvm.py:2512`) and have `!has_arch_pdevs(d) && !has_arch_io_resources(d)`. Guest cannot attach PCI devices to itself.
- **Ratings:**
  - `defect: medium` — missing privilege/PoD-enabled gate and uncoalesced `chunk_order = 0` loop allow 262,144 unpreempted P2M updates per extent (~51-59 ms on release builds, below watchdog panic threshold).
  - `trigger under Qubes defaults: high` — directly callable by any compromised stub domain of a non-PCI HVM qube under default Qubes configuration.

---

## LEAD X44-0132-03 | xen/common/memory.c:552 | guest_remove_page frees removed page before put_gfn flushes deferred P2M TLB (missing XSA-535 in r44)

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_decrease_reservation, arg)` -> `do_memory_op` (`xen/common/memory.c:1562-1611`) -> `decrease_reservation` (`xen/common/memory.c:566-635`, line `618`) -> `guest_remove_page` (`xen/common/memory.c:429-564`, lines `549-557`).
- **What the attacker controls and what goes wrong:**
  - Any multi-vCPU HVM or PVH qube `d` controls `gmfn` in `XENMEM_decrease_reservation` on one vCPU while accessing `gmfn` concurrently on a second vCPU.
  - Quoted code (`xen/common/memory.c:535-557` in `r44`):
    ```c
    rc = guest_physmap_remove_page(d, _gfn(gmfn), mfn, 0);
    ...
    if ( !rc && !is_domain_direct_mapped(d) )
        put_page_alloc_ref(page);

    put_page(page);

    #ifdef CONFIG_X86
     out_put_gfn:
        put_gfn(d, gmfn);
    #endif
    ```
  - On x86 HAP (EPT and NPT), `guest_physmap_remove_page` -> `p2m_remove_page` clears the P2M PTE and sets `p2m->need_flush = true`, deferring the actual EPT/NPT TLB invalidation IPI until the P2M lock is released inside `put_gfn(d, gmfn)` (`xen/arch/x86/mm/p2m-ept.c`, `p2m.c:339-344`). Because `put_page_alloc_ref(page)` and `put_page(page)` at lines 550-552 execute **before** `put_gfn(d, gmfn)` at line 556, the page's reference count drops to `0` and `free_domheap_page(page)` returns the physical page to Xen's free heap while other running vCPUs of `d` still hold a writable cached EPT/NPT TLB translation to that MFN.
  - Consequences:
    - `shown`: Physical page is freed via `free_domheap_page(page)` inside `put_page(page)` (`memory.c:552` -> `arch/x86/mm.c:2531`) prior to `put_gfn(d, gmfn)` (`memory.c:556`) releasing the P2M lock and flushing remote pCPU EPT/NPT TLBs.
    - `inferred`: Another vCPU of `d` can read or write the freed page through its stale EPT/NPT TLB entry after Xen or another domain reallocates the page during the window before `put_gfn` completes the flush.
- **Preconditions under Qubes defaults:**
  - Any HVM or PVH qube with >=2 vCPUs (Qubes default `vcpus = 2` for standard AppVMs, which run in `pvh` mode with HAP EPT/NPT enabled).
- **Decisive observation for a lab test:**
  - Inspect `trees/r44/xen/common/memory.c:549-557` (or `xen-syms` disassembly of `guest_remove_page` in `r44`) and confirm `put_page` is called before `p2m_put_gfn` / `put_gfn`, or under a debug hook in `free_domheap_pages` assert `!p2m_is_locked(p2m_get_hostp2m(d))` / `!p2m->need_flush` and observe the assertion trigger on `XENMEM_decrease_reservation`.
- **Duplicate search:**
  - Upstream **XSA-535 / CVE-2026-119781** (upstream commit `6019959aecb1`, `"xen/mm: reorder page vs gfn release order in guest_remove_page()"`), listed in `xsa-history.tsv`.
  - Tracker grep (`/srv/qubes-lab/tracker`): recorded as missing in Qubes R4.4 weekly ISO packages in `proofs/QubesOS__r4.4-devel__install-from-weekly-iso/recheck/shipped_rpms_srpm_verify.log:146` and `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/10-final-checks.txt:102`. Also missing in `/srv/qubes-lab/repos/xen` (`dev-qubes`).
- **Other tree (`r43`):**
  - **Fixed in `r43`**: `trees/r43/xen/common/memory.c:436-450` has `0507-xsa535-1.patch` applied (`put_gfn(d, gmfn)` runs before `if ( page ) put_page(page)`). Present only in `r44`.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:guest_remove_page` and `xenidx.py query --tree r44 "put_page called before put_gfn releasing p2m lock and flushing TLB"`: checked `xenmem_add_to_physmap_one` (`xen/arch/x86/mm/p2m.c:2083, 2095, 2123`) and `p2m_add_foreign` (`xen/arch/x86/mm/p2m.c:1959, 1980, 1983`), which are the companion sites covered by `0508-xsa535-2.patch` and `0509-xsa535-3.patch` (also absent from `r44`, outside this chunk).
- **Qubes defaults for optional features/modes/parameters:**
  - AppVM virtualization mode: `pvh` (`qubes-core-admin/qubes/vm/qubesvm.py:268`, HAP EPT/NPT), default `vcpus = 2` (`qubes-core-admin/qubes/vm/qubesvm.py`); not guest-modifiable, satisfied out of the box.
- **Ratings:**
  - `defect: high` — upstream-confirmed stale-P2M-TLB use-after-free (XSA-535 / CVE-2026-119781) unpatched in `r44`.
  - `trigger under Qubes defaults: high` — any default 2-vCPU PVH AppVM or HVM qube on Qubes R4.4 (`r44`) reaches `guest_remove_page` via `XENMEM_decrease_reservation`.

---

## LEAD X44-0132-04 | xen/common/memory.c:513 | guest_remove_page accepts special pages and drops their allocation reference to zero

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_decrease_reservation, arg)` -> `do_memory_op` (`xen/common/memory.c:1562-1611`) -> `decrease_reservation` (`xen/common/memory.c:618`) -> `guest_remove_page` (`xen/common/memory.c:429-564`, lines `512-552`).
- **What the attacker controls and what goes wrong:**
  - Any PVH, HVM, or PV guest `d` supplies the GFN (for PVH/HVM) or MFN (for PV) of one of its own `is_special_page(page)` pages — such as `d->shared_info` or a `d->grant_table` shared frame (`PGC_xen_heap`, shared via `share_xen_page_with_guest` at `xen/arch/x86/mm.c:481-512` with `count_info = PGC_xen_heap | PGC_allocated | 1`) — in `XENMEM_decrease_reservation`.
  - Quoted code (`xen/common/memory.c:511-552`):
    ```c
     obtain_page: __maybe_unused;
        page = mfn_to_page(mfn);
        if ( unlikely(!get_page(page, d)) )
        {
            ...
            return -ENXIO;
        }
        ...
        rc = guest_physmap_remove_page(d, _gfn(gmfn), mfn, 0);
        ...
        if ( !rc && !is_domain_direct_mapped(d) )
            put_page_alloc_ref(page);

        put_page(page);
    ```
  - Unlike `xenmem_add_to_physmap_one` (`xen/arch/x86/mm/p2m.c:2078`) and `p2m_add_foreign` (`p2m.c:1954`), which test `is_special_page(mfn_to_page(prev_mfn))` and unhook special pages with `p2m_remove_page` instead of `guest_remove_page`, `guest_remove_page` itself never checks `is_special_page(page)`. `get_page(page, d)` succeeds (`count_info` `1 -> 2`), `guest_physmap_remove_page` unmaps the GFN (or is a no-op returning `0` on PV), `put_page_alloc_ref(page)` clears `PGC_allocated` (`2 -> 1`), and `put_page(page)` drops the count to `0` and calls `free_domheap_page(page)` (`xen/arch/x86/mm.c:2528-2531`).
  - In `free_domheap_pages` (`xen/common/page_alloc.c:2749-2761`), `is_xen_heap_page(pg)` unlinks the page from `d->xenpage_list`, decrements `d->xenheap_pages`, and drops the domain reference when `d->xenheap_pages` reaches `0`, leaving the still-live `d->shared_info` or `d->grant_table` page with `count_info == PGC_xen_heap` (`refcount == 0`).
  - Consequences:
    - `shown`: `PGC_allocated` is cleared and `page->count_info & PGC_count_mask` drops permanently to `0` on `d->shared_info` or `d->grant_table` frames while `d` continues running, unlinking them from `d->xenpage_list` and causing every subsequent `get_page(page, d)` (such as dom0 foreign mappings or `arch_domain_soft_reset` at `xen/arch/x86/domain.c:1051`) to fail.
    - `shown`: If any `PGC_extra` domheap page (`!is_xen_heap_page(page)`) with `count_info == (PGC_extra | PGC_allocated | 1)` (no extra type ref held) is mapped in `d`'s P2M, `put_page_alloc_ref` + `put_page` frees it back to the domheap allocator (`page_alloc.c:2766-2818`).
- **Preconditions under Qubes defaults:**
  - Any PVH AppVM, HVM qube, driver domain, or PV64 stub domain under Qubes defaults (`XENMEM_decrease_reservation` on `DOMID_SELF` is permitted for every domain).
- **Decisive observation for a lab test:**
  - From a test guest, map `XENMAPSPACE_shared_info` at a free GFN via `XENMEM_add_to_physmap`, call `XENMEM_decrease_reservation` on that GFN, and observe that `decrease_reservation` returns `1` (instead of `-EPERM` / `0` extents done) and a subsequent dom0 `xc_map_foreign_range` on `shared_info_frame` fails because the page's refcount is `0`.
- **Duplicate search:**
  - Fixed upstream in Xen `staging` after 4.22.0 by commit `1c07278d9083` (`"xen/mm: refuse to deal with special pages in guest_remove_page()"`, Dec 2026), noted in tracker `advisories/01-in-qubes-threat-model-qsb/00a-HIGH-xen-ioreq-p2m-host-page-uaf.md:173` and `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/logs/re-check/03-inspect-code.txt:1418-1473` (not yet present in `/srv/qubes-lab/repos/xen` `dev-qubes`, `r44`, or `r43`).
  - `xsa-history.tsv`: no XSA assigned.
- **Other tree (`r43`):**
  - `trees/r43/xen/common/memory.c:398-450` has the same missing `is_special_page(page)` check.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:guest_remove_page`: checked `XENMEM_remove_from_physmap` (`memory.c:1771-1804`, only unmaps from P2M without `put_page_alloc_ref`), `xenmem_add_to_physmap_one` (`p2m.c:2078`, guards `guest_remove_page` with `!is_special_page`), `p2m_add_foreign` (`p2m.c:1954`, guards with `!is_special_page`), and `steal_page` (`arch/x86/mm.c:4399`, rejects `is_special_page(page)`). Only `decrease_reservation` -> `guest_remove_page` lacked the check.
- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_GRANT_TABLE=y` (`trees/r44/xen/.config`): enabled for all domains; `shared_info` allocated for all non-system domains. No optional feature required.
- **Ratings:**
  - `defect: medium` — violates Xen's special-page lifetime invariant (`count_info >= 1` for the life of the domain) and breaks foreign mappings / soft-reset on the guest's own `shared_info` and `grant_table` frames, without crossing into another domain's memory for `PGC_xen_heap` pages.
  - `trigger under Qubes defaults: high` — any PVH, HVM, or PV domain can trigger it in two hypercalls (`XENMEM_add_to_physmap` + `XENMEM_decrease_reservation`).

---

## LEAD X44-0132-05 | xen/common/memory.c:939 | memory_exchange fail path leaks d->tot_pages and domain reference when assign_pages fails on dying domain

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_exchange, arg)` -> `do_memory_op` (`xen/common/memory.c:1638`) -> `memory_exchange` (`xen/common/memory.c:662-957`, stealing input pages at `815` and hitting `fail:` at `932-944`).
- **What the attacker controls and what goes wrong:**
  - A PV64 domain `d` (such as a compromised PV64 stub domain targeting itself, `exch.in.domid = DOMID_SELF`) calls `XENMEM_exchange` with `in.extent_order >= 1` (or `in.extent_order < out.extent_order`, so `in_chunk_order >= 1`, >=2 input pages per chunk) where the first input page in the chunk is a valid owned unmapped RAM page (`steal_page` succeeds at line 815 and adds it to `in_chunk_list`) and a subsequent input page in the same chunk fails (`!mfn_valid(mfn)` at `804`, `steal_page` error at `815`, `__copy_from_guest_offset` `-EFAULT` at `781`, or `alloc_domheap_pages` `-ENOMEM` at `834`), jumping to `goto fail;`.
  - Quoted code (`xen/common/memory.c:815, 870-896, 932-944`):
    ```c
                rc = steal_page(d, page, MEMF_no_refcount);
    ...
        /* Assign each output page to the domain. */
        for ( j = 0; (page = page_list_remove_head(&out_chunk_list)); ++j )
        {
            if ( assign_page(page, exch.out.extent_order, d,
                             MEMF_no_refcount) )
            {
                unsigned long dec_count;
                bool drop_dom_ref;
                ...
                dec_count = (((1UL << exch.in.extent_order) *
                              (1UL << in_chunk_order)) -
                             (j * (1UL << exch.out.extent_order)));

                nrspin_lock(&d->page_alloc_lock);
                drop_dom_ref = (dec_count &&
                                !domain_adjust_tot_pages(d, -dec_count));
                nrspin_unlock(&d->page_alloc_lock);

                if ( drop_dom_ref )
                    put_domain(d);

                free_domheap_pages(page, exch.out.extent_order);
                goto dying;
            }
    ...
     fail:
        while ( (page = page_list_remove_head(&in_chunk_list)) )
            if ( assign_pages(page, 1, d, MEMF_no_refcount) )
            {
                BUG_ON(!d->is_dying);
                free_domheap_page(page);
            }
    ```
  - In `steal_page(d, page, MEMF_no_refcount)` (`xen/arch/x86/mm.c:4443-4450`), `page_set_owner(page, NULL)` and `page_list_del(page, &d->page_list)` execute, while `domain_adjust_tot_pages(d, -1)` is **skipped** because `MEMF_no_refcount` is set.
  - If `d->is_dying` becomes non-zero concurrently (e.g. dom0 destroys the stub domain during qube shutdown) before `fail:` runs `assign_pages(page, 1, d, MEMF_no_refcount)` at line 939, `assign_pages` returns `-EINVAL` (`xen/common/page_alloc.c:2584-2589`). Line 942 then calls `free_domheap_page(page)`. Inside `free_domheap_pages` (`xen/common/page_alloc.c:2743, 2766, 2804-2816`), `struct domain *d = page_get_owner(pg)` is `NULL`, so it takes the `else` branch (`drop_dom_ref = false`) and **never calls `domain_adjust_tot_pages(d, -1)` or `put_domain(d)`** — unlike lines 887-893 right above in the output loop.
  - Consequences:
    - `shown`: Every stolen page on `in_chunk_list` freed at line 942 leaves `d->tot_pages` permanently inflated by `+1` with no backing page on `d->page_list`.
    - `shown`: Because `domain_relinquish_resources` -> `relinquish_memory` frees only pages on `d->page_list`, `d->tot_pages` never reaches `0`, so the domain reference acquired via `get_knownalive_domain(d)` when `tot_pages` became non-zero (`page_alloc.c:2648-2649`) is never released by `put_domain(d)`, leaking `struct domain *d` permanently as a zombie domain (including its domid under Qubes patch `1011` and remaining `struct domain` / per-domain allocations).
- **Preconditions under Qubes defaults:**
  - Compromised PV64 stub domain (`!paging_mode_external(d)`) calling `XENMEM_exchange` on `DOMID_SELF` in a loop (with 1 valid unmapped page + 1 invalid MFN in an order-1 extent) while dom0 kills the stub domain (`domain_kill(d)` sets `d->is_dying = DOMDYING_dying`).
- **Decisive observation for a lab test:**
  - Run a PV64 test domain (or stub domain) repeatedly invoking `XENMEM_exchange` with `in.extent_order = 1`, `out.extent_order = 1`, `nr_extents = 1` where `gmfn` owns page `0` (`count_info == PGC_allocated | 1`) and `gmfn + 1` is unowned/pinned so `steal_page` fails on `k = 1`, while dom0 runs `xl destroy` on that domain; observe `xl list` retaining a permanent `(null)` / dying zombie domain with `tot_pages > 0` that never finishes destruction.
- **Duplicate search:**
  - `git log -L 930,950:xen/common/memory.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): unfixed at `dev-qubes` HEAD.
  - `xsa-history.tsv`: incomplete fix of **XSA-159** (`eedecb3cf0b2`) and **XSA-287** (`3d4868a481ee`, which replaced `put_page` with `free_domheap_page(page)` at `fail:` without adding the `domain_adjust_tot_pages` / `put_domain` logic present at lines 887-893).
  - Tracker grep (`/srv/qubes-lab/tracker`) for `memory_exchange`: zero matches.
- **Other tree (`r43`):**
  - `trees/r43/xen/common/memory.c:830-836` has the identical `fail:` code and defect.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:memory_exchange` and `xenidx.py query --tree r44 "steal_page MEMF_no_refcount assign_pages fails on dying domain tot_pages"`: checked the only other caller of `steal_page` in Xen, `gnttab_transfer` (`xen/common/grant_table.c:2339, 2431-2468`). `gnttab_transfer` calls `steal_page(d, page, 0)` (which decrements source `d->tot_pages` immediately) and on destination `assign_pages(page, 1, e, MEMF_no_refcount)` failure explicitly runs `drop_dom_ref = !domain_adjust_tot_pages(e, -1); if ( drop_dom_ref ) put_domain(e);` (`grant_table.c:2456-2465`), confirming `memory_exchange:938-943` is uniquely missing this accounting rollback.
- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_PV=y` (`trees/r44/xen/.config`) and PV64 Linux stub domain (`tools/libs/light/libxl_dm.c:2070`, `LIBXL_DOMAIN_TYPE_PV`), enabled by default for all HVM qubes (`sys-net`, `sys-usb`, standalone HVMs).
- **Ratings:**
  - `defect: high` — definite domain reference count and `tot_pages` accounting leak on a reachable error path during concurrent domain destruction, leaving an undestroyable zombie `struct domain`.
  - `trigger under Qubes defaults: medium` — requires a compromised PV64 stub domain to run a multi-page `XENMEM_exchange` chunk concurrently with `domain_kill` when the qube/stubdom is shut down or destroyed.

---

## LEAD X44-0132-06 | xen/common/memory.c:704 | memory_exchange omits chunk alignment check on nr_exchanged causing unchecked sub-index copy

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_exchange, arg)` (native 64-bit hypercall entry, bypassing `compat_memory_op`) -> `do_memory_op` (`xen/common/memory.c:1638`) -> `memory_exchange` (`xen/common/memory.c:662-957`, lines `704-723, 763, 781-782, 951`).
- **What the attacker controls and what goes wrong:**
  - Any 64-bit caller (PV64 stub domain, or 64-bit PVH/HVM qube before `steal_page` runs at line 815) supplies `exch.in.extent_order < exch.out.extent_order` (e.g. `in.extent_order = 0`, `out.extent_order = 1`, so `in_chunk_order = 1`), `in.nr_extents = 2`, `out.nr_extents = 1`, and an unaligned `exch.nr_exchanged = 1`.
  - Quoted code (`xen/common/memory.c:704-723, 763-786, 951`):
    ```c
    if ( !guest_handle_subrange_okay(exch.in.extent_start, exch.nr_exchanged,
                                     exch.in.nr_extents - 1) )
    {
        rc = -EFAULT;
        goto fail_early;
    }

    if ( exch.in.extent_order <= exch.out.extent_order )
    {
        in_chunk_order  = exch.out.extent_order - exch.in.extent_order;
        out_chunk_order = 0;

        if ( !guest_handle_subrange_okay(exch.out.extent_start,
                                         exch.nr_exchanged >> in_chunk_order,
                                         exch.out.nr_extents - 1) )
    ...
    for ( i = (exch.nr_exchanged >> in_chunk_order);
          i < (exch.in.nr_extents >> in_chunk_order);
          i++ )
    {
        ...
        for ( j = 0; j < (1UL << in_chunk_order); j++ )
        {
            if ( unlikely(__copy_from_guest_offset(
                &gmfn, exch.in.extent_start, (i<<in_chunk_order)+j, 1)) )
    ...
    exch.nr_exchanged = i << in_chunk_order;
    ```
  - Compare 32-bit `compat_memory_op` (`xen/common/compat/memory.c:172`), which explicitly enforces:
    ```c
    (order_delta > 0 && (cmp.xchg.nr_exchanged & ((1U << order_delta) - 1)))
    ```
    Native `memory_exchange` lacks that check. With `in_chunk_order = 1` and `exch.nr_exchanged = 1`, line 704 only validates `exch.in.extent_start` at index `1` (`first = 1, last = 1`), leaving index `0` (`(i << in_chunk_order) + 0`) **unvalidated** by `guest_handle_subrange_okay` (`access_ok`). Line 763 then sets `i = 1 >> 1 = 0`, and line 781 calls `__copy_from_guest_offset(&gmfn, exch.in.extent_start, 0, 1)` (`__copy_from_guest_pv`, which skips `access_ok`) on unvalidated index `0` (for example with `exch.in.extent_start = HYPERVISOR_VIRT_END - 8`, where `(unsigned long)hnd.p + 1 * 8 == HYPERVISOR_VIRT_END` passes `__addr_ok` at line 704 while index `0` points inside `[HYPERVISOR_VIRT_START, HYPERVISOR_VIRT_END)`).
  - On Qubes x86-64 builds, `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` (`trees/r44/xen/.config:72`) inserts `guest_access_mask_ptr` inside `get_guest_size` / `copy_from_guest_ll` (`xen/arch/x86/include/asm/asm-defns.h:64-101`), converting any pointer in `[HYPERVISOR_VIRT_START, HYPERVISOR_VIRT_END)` into a non-canonical address that faults cleanly to the exception fixup table (`-EFAULT`) instead of reading Xen memory.
  - Consequences:
    - `shown`: `__copy_from_guest_offset` at line 781 reads up to `(1UL << in_chunk_order) - 1` guest-handle elements below the subrange validated by `guest_handle_subrange_okay` at line 704, violating `__copy_from_guest_offset`'s `access_ok` precondition (`xen/include/xen/guest_access.h:127-130`; blocked from reading Xen VAs on x86-64 when `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`).
    - `shown`: On failure of chunk `i = exch.nr_exchanged >> in_chunk_order` (or if `nr_exchanged` was unaligned on entry), line 951 writes back `exch.nr_exchanged = i << in_chunk_order`, which is smaller than the caller's input `exch.nr_exchanged`, moving `nr_exchanged` backwards; if chunk `0` succeeds on a PV domain, indices `0 .. exch.nr_exchanged - 1` are re-exchanged a second time despite `nr_exchanged` claiming they were already exchanged.
- **Preconditions under Qubes defaults:**
  - Any 64-bit PV64 stub domain, PVH AppVM, or 64-bit HVM qube invoking 64-bit `HYPERVISOR_memory_op(XENMEM_exchange, ...)` reaches line 781; `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` is enabled in Qubes `xen/.config`.
- **Decisive observation for a lab test:**
  - From a 64-bit guest, call `XENMEM_exchange` with `in.extent_order = 0`, `out.extent_order = 1`, `in.nr_extents = 2`, `out.nr_extents = 1`, `nr_exchanged = 1`, `in.extent_start` pointing to a 2-element array `[gfn0, gfn1]` where page `gfn0` is unmapped: observe that Xen does **not** return `-EINVAL` (unlike 32-bit compat mode), reads `in.extent_start[0]`, and writes back `exch.nr_exchanged = 0` (`< 1`) on exit.
- **Duplicate search:**
  - `git log -L 700,740:xen/common/memory.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): introduced as an **incomplete fix of XSA-212 / CVE-2017-7228** (`938fd2586eb0`, `"memory: properly check guest memory ranges in XENMEM_exchange handling"`), still unfixed at `dev-qubes` HEAD.
  - Tracker grep (`/srv/qubes-lab/tracker`) for `memory_exchange` / `XSA-212`: no match.
- **Other tree (`r43`):**
  - `trees/r43/xen/common/memory.c:596-678` has the identical code and missing alignment check.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:memory_exchange` and `xenidx.py query --tree r44 "guest_handle_subrange_okay unaligned start index shifted by chunk order"`: checked every other `guest_handle_subrange_okay` call in `r44` (`memory.c:122, 238, 571, 1123-1125` and `common/livepatch.c:1340, 1342`). All other call sites access the handle starting sequentially at the exact `first` argument passed to `guest_handle_subrange_okay` without right-shifting `first`.
- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y` (`trees/r44/xen/.config:72`, default `y` on x86_64): active and not guest-modifiable, mitigating the `access_ok` bypass on PV64.
- **Ratings:**
  - `defect: medium` — clear validation mismatch between `guest_handle_subrange_okay` (`first = exch.nr_exchanged`) and `__copy_from_guest_offset` (`(exch.nr_exchanged >> in_chunk_order) << in_chunk_order`), mitigated from hypervisor VA read on x86-64 by `CONFIG_SPECULATIVE_HARDEN_GUEST_ACCESS=y`.
  - `trigger under Qubes defaults: high` — any 64-bit guest reaches the unaligned sub-index read and backwards `nr_exchanged` writeback in a single hypercall.

---

## LEAD X44-0132-07 | xen/common/memory.c:1063 | xenmem_add_to_physmap performs narrow range IOTLB flush and skips flush when done==0 (missing XSA-537 in r44)

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_add_to_physmap, arg)` with `space = XENMAPSPACE_gmfn_range` (`do_memory_op` at `xen/common/memory.c:1690-1727`) or `HYPERVISOR_dm_op(domid, 1, XEN_DMOP_relocate_memory)` (`dm_op` at `xen/arch/x86/hvm/dm.c:559-592`) -> `xenmem_add_to_physmap` (`xen/common/memory.c:959-1098`, lines `1022-1081`).
- **What the attacker controls and what goes wrong:**
  - A PCI-passthrough driver domain `d` (such as `sys-net` or `sys-usb`, where `is_iommu_enabled(d)` is true), or its compromised PV64 stub domain (`sys-net-dm` / `sys-usb-dm`), controls `xatp.space = XENMAPSPACE_gmfn_range`, `xatp.idx`, `xatp.gpfn`, and `xatp.size`.
  - Quoted code (`xen/common/memory.c:1022-1081` in `r44`):
    ```c
    if ( is_iommu_enabled(d) )
    {
       this_cpu(iommu_dont_flush_iotlb) = 1;
       extra.ppage = &pages[0];
    }

    while ( xatp->size > done )
    {
        rc = xenmem_add_to_physmap_one(d, XENMAPSPACE_gmfn, extra,
                                       xatp->idx, _gfn(xatp->gpfn));
        if ( rc < 0 )
            break;
        ...
    }

    if ( is_iommu_enabled(d) )
    {
        ...
        this_cpu(iommu_dont_flush_iotlb) = 0;

        if ( likely(adjust > 0) )
            adjust = done;

        ret = iommu_iotlb_flush(d, _dfn(xatp->idx - adjust), done,
                                IOMMU_FLUSHF_modified);
        ...
        for ( i = 0; i < done; ++i )
            put_page(pages[i]);

        ret = iommu_iotlb_flush(d, _dfn(xatp->gpfn - adjust), done,
                                IOMMU_FLUSHF_added | IOMMU_FLUSHF_modified);
    ```
  - While `this_cpu(iommu_dont_flush_iotlb) = 1` suppresses per-page IOTLB invalidations, two defects occur:
    1. IOMMU page-table operations inside `xenmem_add_to_physmap_one` (freeing all-empty IOMMU page tables or coalescing contiguous entries into superpages on Intel VT-d and AMD-Vi) can require `IOMMU_FLUSHF_all`, which is not propagated back; lines 1063 and 1077 issue narrow page-range `iommu_iotlb_flush` calls without `IOMMU_FLUSHF_all`, leaving stale paging-structure / IOTLB entries cached in the IOMMU.
    2. If `xenmem_add_to_physmap_one` fails on the first iteration (`done == 0`) **after** already removing an existing mapping at `gpfn` (`guest_remove_page` or `p2m_remove_page` at `p2m.c:2080-2088`) and before `p2m_add_page` (`p2m.c:2092`) succeeds, `done` is `0`, and `iommu_iotlb_flush` (`xen/drivers/passthrough/iommu.c:485: if ( ... || !page_count || ... ) return 0;`) returns `0` without flushing the IOTLB at all.
  - Consequences:
    - `shown`: `iommu_iotlb_flush` is skipped completely when `done == 0` (`iommu.c:485`) and omits `IOMMU_FLUSHF_all` when IOMMU paging structures are modified (`memory.c:1063, 1077`).
    - `inferred`: An assigned PCI device in `sys-net` or `sys-usb` can retain stale IOMMU IOTLB / paging-structure translations to unmapped or freed physical pages and DMA to or from reused host memory.
- **Preconditions under Qubes defaults:**
  - Any PCI-passthrough HVM qube (`sys-net` or `sys-usb`, `is_iommu_enabled(d) == true`) or its stub domain on Qubes R4.4 (`r44`).
- **Decisive observation for a lab test:**
  - Inspect `trees/r44/xen/common/memory.c:1063-1080` (or `xen-syms` disassembly of `xenmem_add_to_physmap` in `r44`) confirming two calls to `iommu_iotlb_flush` rather than `iommu_iotlb_flush_all`, or trace IOTLB flush count when `xenmem_add_to_physmap` (`XENMAPSPACE_gmfn_range`, `size = 1`) fails after `p2m_remove_page` (`done == 0`) and observe zero IOTLB invalidation commands issued.
- **Duplicate search:**
  - Upstream **XSA-537 / CVE-2026-119786** (upstream commit `1de334a3ef7a`, `"xen/iommu: force full IOMMU TLB flush in xenmem_add_to_physmap()"`), listed in `xsa-history.tsv`.
  - Tracked in `/srv/qubes-lab/tracker/advisories/02-outside-threat-model-worth-fixing/80-HIGH-UPSTREAM-xen-xsa-537-iommu-flush-pci-qubes.md` and `proofs/QubesOS__qubes-vmm-xen__2026-12-15-xsa-533-541/` (`EXP-U60-01`). Also absent from `/srv/qubes-lab/repos/xen` (`dev-qubes`).
- **Other tree (`r43`):**
  - **Fixed in `r43`**: `trees/r43/xen/common/memory.c:931-946` has `0511-xsa537.patch` applied (calling `iommu_iotlb_flush_all(d, IOMMU_FLUSHF_added | IOMMU_FLUSHF_modified)` unconditionally before freeing `pages[i]`). Present only in `r44`.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:xenmem_add_to_physmap` and `xenidx.py query --tree r44 "iommu_dont_flush_iotlb batch suppress IOTLB flush before put_page"`: checked all references to `iommu_dont_flush_iotlb` across `r44` (`drivers/passthrough/iommu.c:66, 393, 461`, `arch/x86/mm/p2m-ept.c:977`, `common/memory.c:530, 1024, 1058`). `xenmem_add_to_physmap` is the only site in `r44` that sets `iommu_dont_flush_iotlb = 1` (and `guest_remove_page:530-539` temporarily clears it to `false`).
- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_HAS_PASSTHROUGH=y` (`trees/r44/xen/.config:104`), IOMMU required and enabled by default in Qubes OS, and `sys-net` / `sys-usb` have PCI devices assigned (`is_iommu_enabled(d) == true`) by default.
- **Ratings:**
  - `defect: high` — upstream-confirmed IOMMU IOTLB flush omission / DMA use-after-free (XSA-537 / CVE-2026-119786) unpatched in `r44`.
  - `trigger under Qubes defaults: high` — directly reachable from default `sys-net` and `sys-usb` driver domains (or their stub domains) on Qubes R4.4 (`r44`).

---

## LEAD X44-0132-08 | xen/common/memory.c:1227 | get_reserved_device_memory reachable without XSM check leaks host RMRR/IVMD PFNs and PCI SBDFs

- **Path from attacker to line:**
  - 64-bit `HYPERVISOR_memory_op(XENMEM_reserved_device_memory_map, arg)` -> `do_memory_op` (`xen/common/memory.c:1995-2020`, line `2010`) -> `iommu_get_reserved_device_memory` (`xen/drivers/passthrough/iommu.c:678-690`) -> `intel_iommu_get_reserved_device_memory` (`xen/drivers/passthrough/vtd/dmar.c:1155-1181`) or `amd_iommu_get_reserved_device_memory` (`xen/drivers/passthrough/amd/iommu_map.c:694-768`) -> `get_reserved_device_memory` (`xen/common/memory.c:1227-1254`). (32-bit HVM/PVH callers likewise reach `compat/memory.c:27-54` via `compat_memory_op` at `xen/common/compat/memory.c:382-408`.)
- **What the attacker controls and what goes wrong:**
  - Any unprivileged PVH AppVM, HVM qube, stub domain, or driver domain supplies `struct xen_reserved_device_memory_map` with `flags = XENMEM_RDM_ALL` (or `flags = 0` and chosen `dev.pci.{seg,bus,devfn}`), `nr_entries`, and `buffer`.
  - Quoted code (`xen/include/public/memory.h:581-585, 614`, `xen/common/memory.c:1227-1254`, and `xen/common/memory.c:1995-2012`):
    ```c
    /* public/memory.h:581-614 (inside #if defined(__XEN__) || defined(__XEN_TOOLS__)) */
    /*
     * With some legacy devices, certain guest-physical addresses cannot safely
     * be used for other purposes, e.g. to map guest RAM.  This hypercall
     * enumerates those regions so the toolstack can avoid using them.
     */
    #define XENMEM_reserved_device_memory_map   27
    ...
    #endif /* defined(__XEN__) || defined(__XEN_TOOLS__) */
    ```
    ```c
    /* xen/common/memory.c:1227-1254 */
    static int cf_check get_reserved_device_memory(
        xen_pfn_t start, xen_ulong_t nr, u32 id, void *ctxt)
    {
        struct get_reserved_device_memory *grdm = ctxt;
        uint32_t sbdf = PCI_SBDF(grdm->map.dev.pci.seg, grdm->map.dev.pci.bus,
                                 grdm->map.dev.pci.devfn).sbdf;

        if ( !(grdm->map.flags & XENMEM_RDM_ALL) && (sbdf != id) )
            return 0;

        if ( !nr )
            return 1;

        if ( grdm->used_entries < grdm->map.nr_entries )
        {
            struct xen_reserved_device_memory rdm = {
                .start_pfn = start, .nr_pages = nr
            };

            if ( __copy_to_guest_offset(grdm->map.buffer, grdm->used_entries,
                                        &rdm, 1) )
                return -EFAULT;
        }

        ++grdm->used_entries;

        return 1;
    }
    ```
    ```c
    /* xen/common/memory.c:1995-2012 */
    case XENMEM_reserved_device_memory_map:
    {
        struct get_reserved_device_memory grdm;

        if ( unlikely(start_extent) )
            return -EINVAL;

        if ( copy_from_guest(&grdm.map, arg, 1) ||
             !guest_handle_okay(grdm.map.buffer, grdm.map.nr_entries) )
            return -EFAULT;

        if ( grdm.map.flags & ~XENMEM_RDM_ALL )
            return -EINVAL;

        grdm.used_entries = 0;
        rc = iommu_get_reserved_device_memory(get_reserved_device_memory,
                                              &grdm);
    ```
  - Although `XENMEM_reserved_device_memory_map` is part of the `__XEN_TOOLS__` interface (used exclusively by `xc_reserved_device_memory_map` in `tools/libs/ctrl/xc_domain.c:797`; `hvmloader` never calls it) and every other tools-only `XENMEM_*` subop (`XENMEM_claim_pages`, `XENMEM_paging_op`, `XENMEM_access_op`, `XENMEM_sharing_op`, and `XENMEM_machine_memory_map` via `xsm_machine_memory_map(XSM_PRIV)` at `xen/arch/x86/mm.c:4846`) enforces an XSM privilege check, `XENMEM_reserved_device_memory_map` has **no** XSM hook (neither dummy XSM nor FLASK `access_vectors` defines one) and no domain-privilege or PCI-ownership check.
  - Consequences:
    - `shown`: Any unprivileged guest (including networkless or PCI-less PVH AppVMs) receives all host machine physical PFN ranges (`start_pfn`, `nr_pages`) of ACPI DMAR RMRR regions (Intel VT-d, `dmar.c:1169`), AMD IVMD unity-map and exclusion regions (`iommu_map.c:745, 757`), and Xen's own extra reserved device memory such as `xhci-dbc` DMA buffers (`xen/drivers/char/xhci-dbc.c:1443`), and with `flags = 0` can query arbitrary `seg:bus:dev.fn` values to discover which host PCI SBDFs own reserved regions.
    - `shown`: On AMD-Vi hosts (`amd_iommu_get_reserved_device_memory`, `xen/drivers/passthrough/amd/iommu_map.c:702-766`), each unprivileged call loops synchronously over `0 .. ivrs_bdf_entries - 1` (up to 65,536 BDFs) without `hypercall_preempt_check()`, acquiring and releasing the global `pcidevs_lock()` (`iommu_map.c:715-717`) for every unmapped BDF and invoking `find_iommu_for_device(sbdf)` if a `pci_dev` exists without an assigned `iommu`.
- **Preconditions under Qubes defaults:**
  - Any PVH AppVM, HVM qube, stub domain, or driver domain on any Qubes OS host (`iommu_enabled == true` is mandatory on Qubes OS).
- **Decisive observation for a lab test:**
  - From an unprivileged PVH AppVM with no PCI devices, invoke `HYPERVISOR_memory_op(27 /* XENMEM_reserved_device_memory_map */, &map)` with `flags = 1` (`XENMEM_RDM_ALL`), `nr_entries = 16`, and a 16-entry guest buffer: observe `rc == 0` (instead of `-EPERM`) and `map.nr_entries` populated with the host's hardware RMRR/IVMD machine PFN ranges matching dom0 `xl dmesg` RMRR/IVMD addresses.
- **Duplicate search:**
  - `git log -L 1227,1254:xen/common/memory.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): missing XSM check has existed since commit `9568438113` (`introduce XENMEM_reserved_device_memory_map`) and remains unfixed at `dev-qubes` HEAD.
  - `xsa-history.tsv`: no XSA covers `XENMEM_reserved_device_memory_map` or `get_reserved_device_memory`.
  - Tracker grep (`/srv/qubes-lab/tracker`) for `get_reserved_device_memory` / `reserved_device_memory_map`: zero matches.
- **Other tree (`r43`):**
  - `trees/r43/xen/common/memory.c:1079-1106, 1838-1863` and `trees/r43/xen/common/compat/memory.c:27-54, 382-408` have the identical code and missing XSM check.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:get_reserved_device_memory` and `xenidx.py query --tree r44 "hypercall subop enumerating host memory or PCI devices without XSM check"`: checked 32-bit `get_reserved_device_memory` in `xen/common/compat/memory.c:27-54, 382-408` (same missing XSM check — `compat_memory_op` executes `iommu_get_reserved_device_memory` directly rather than delegating to `do_memory_op`) and checked all other `do_memory_op` and `arch_memory_op` subops (`XENMEM_machine_memory_map` checks `xsm_machine_memory_map(XSM_PRIV)` at `arch/x86/mm.c:4846`; `XENMEM_claim_pages` checks `xsm_claim_pages(XSM_PRIV)` at `memory.c:1851`; `XENMEM_get_vnumainfo` checks `xsm_get_vnumainfo(XSM_TARGET, d)` at `memory.c:1871`).
- **Qubes defaults for optional features/modes/parameters:**
  - `CONFIG_HAS_PASSTHROUGH=y` (`trees/r44/xen/.config:104`) and `iommu_enabled = 1` (required by Qubes OS); `# CONFIG_XSM is not set` (note that even with `CONFIG_XSM_FLASK=y`, no XSM hook exists in `do_memory_op` or `compat_memory_op` for `XENMEM_reserved_device_memory_map`).
- **Ratings:**
  - `defect: medium` — missing privilege/XSM gate on a `__XEN_TOOLS__` hypercall leaks host physical RMRR/IVMD/`xhci-dbc` machine addresses and PCI topology to every unprivileged guest and exposes global `pcidevs_lock()` iteration across `ivrs_bdf_entries` on AMD-Vi.
  - `trigger under Qubes defaults: high` — callable unconditionally by every PVH, HVM, and PV guest on Qubes R4.3 and R4.4.

---

## LEAD X44-0132-09 | xen/common/memory.c:1379 | _acquire_resource returns unlocked unreferenced MFNs to set_foreign_p2m_entry without owner check

- **Path from attacker to line:**
  - `HYPERVISOR_memory_op(XENMEM_acquire_resource, arg)` -> `do_memory_op` (`xen/common/memory.c:2024`) -> `acquire_resource` (`xen/common/memory.c:1402-1548`, passing `arch_acquire_resource_check(currd)` at `1411` and `xsm_domain_resource_map(XSM_DM_PRIV, d)` at `1437`, calling `_acquire_resource` at `1480` and `set_foreign_p2m_entry` at `1510`) -> `_acquire_resource` (`xen/common/memory.c:1379-1400`) -> `acquire_ioreq_server` (`xen/common/memory.c:1314-1347`) / `gnttab_acquire_resource` (`xen/common/grant_table.c:4254-4315`) / `acquire_vmtrace_buf` (`xen/common/memory.c:1350-1371`).
- **What the attacker controls and what goes wrong:**
  - A translated (`paging_mode_translate(currd)`) caller passing `xsm_domain_resource_map(XSM_DM_PRIV, d)` (such as a PVH stub domain targeting its HVM domain `d`) supplies `xmar.domid = d`, `xmar.type` (e.g. `XENMEM_resource_ioreq_server`), `xmar.id`, `xmar.frame`, `xmar.nr_frames`, and `xmar.frame_list` (GFNs in `currd`, placed in slow/unpopulated or multi-page guest memory to widen `copy_from_guest` at `memory.c:1505`).
  - Quoted code (`xen/common/memory.c:1331-1343, 1379-1399, 1480-1516`, `xen/arch/x86/mm/p2m.c:1175-1182`, and `xen/arch/x86/include/asm/p2m.h:1065-1077`):
    ```c
    /* xen/common/memory.c:1335-1340 (acquire_ioreq_server, called by _acquire_resource:1389) */
        rc = ioreq_server_get_frame(d, id, frame + i, &mfn);
        if ( rc )
            return rc;

        mfn_list[i] = mfn_x(mfn);
    ```
    ```c
    /* xen/common/memory.c:1480-1516 (acquire_resource) */
        rc = _acquire_resource(d, xmar.type, xmar.id, xmar.frame,
                               todo, mfn_list);
        ...
        else /* paging_mode_translate(currd) */
        {
            xen_pfn_t gfn_list[ARRAY_SIZE(mfn_list)];
            unsigned int i;

            if ( copy_from_guest(gfn_list, xmar.frame_list, done) )
                rc = -EFAULT;

            for ( i = 0; !rc && i < done; i++ )
            {
                rc = set_foreign_p2m_entry(currd, d, gfn_list[i],
                                           _mfn(mfn_list[i]));
    ```
    ```c
    /* xen/arch/x86/mm/p2m.c:1175-1182 */
    int set_foreign_p2m_entry(struct domain *d, const struct domain *fd,
                              unsigned long gfn, mfn_t mfn)
    {
        ASSERT(arch_acquire_resource_check(d));

        return set_typed_p2m_entry(d, gfn, mfn, PAGE_ORDER_4K, p2m_map_foreign,
                                   p2m_get_hostp2m(d)->default_access);
    }
    ```
    ```c
    /* xen/arch/x86/include/asm/p2m.h:1065-1075 (p2m_entry_modify) */
    case p2m_map_foreign:
        if ( !mfn_valid(nfn) || p2m != p2m_get_hostp2m(p2m->domain) )
        ...
        if ( !page_get_owner_and_reference(mfn_to_page(nfn)) )
            return -EBUSY;

        p2m->nr_foreign++;
    ```
  - All three backends of `_acquire_resource` (`acquire_ioreq_server` after `ioreq_server_get_frame` unlocks `d->ioreq_server.lock` at `ioreq.c:837`; `gnttab_acquire_resource` after `grant_write_unlock(gt)` at `grant_table.c:4312`; `acquire_vmtrace_buf` with no lock at `memory.c:1354-1368`, which also reads `v->vmtrace.pg` twice at `1361` and `1365`) return raw MFN values in `mfn_list[]` **without holding a page reference**.
  - Unlike `p2m_add_foreign` (`xen/arch/x86/mm/p2m.c:1936, 1968, 1983`, which holds `page = get_page_from_gfn(fdom, ...)` across `set_foreign_p2m_entry`) and unlike Arm's `set_foreign_p2m_entry` (`xen/arch/arm/p2m.c:244`, which checks `if ( !get_page(page, fd) ) return -EINVAL;`), x86's `set_foreign_p2m_entry` **ignores parameter `fd` (`d`)** and `p2m_entry_modify` calls `page_get_owner_and_reference(mfn_to_page(nfn))`, which succeeds regardless of which domain owns `nfn`!
  - If the resource page in `d` is freed after `_acquire_resource` drops its lock and before `p2m_entry_modify` runs (either by a second vCPU of `currd` calling `XEN_DMOP_destroy_ioreq_server`, or by dom0 concurrently destroying `d` via `domain_kill(d)` -> `ioreq_server_destroy_all` / `vmtrace_free_buffer` / `grant_table_destroy`) and reallocated from the domheap to another domain `D_victim` (including `dom0` or another qube), `p2m_entry_modify` acquires a reference on `D_victim`'s page and maps it read-write (`default_access`) into `currd`'s EPT/NPT P2M.
  - Consequences:
    - `shown`: `_acquire_resource` returns unlocked, unreferenced MFNs while x86 `set_foreign_p2m_entry` ignores `fd` and `p2m_entry_modify` accepts any non-NULL page owner via `page_get_owner_and_reference`.
    - `inferred`: Concurrent free and reallocation of the target resource frame between `_acquire_resource` and `p2m_entry_modify` maps another domain's newly allocated RAM page read-write into a translated caller's P2M.
- **Preconditions under Qubes defaults:**
  - Caller `currd` must pass `xsm_domain_resource_map(XSM_DM_PRIV, d)` **and** have `paging_mode_translate(currd) == true`. Under current Qubes defaults (`tools/libs/light/libxl_dm.c:2070`), device-model stub domains are created as `LIBXL_DOMAIN_TYPE_PV` (`!paging_mode_translate(currd)`, which takes the `copy_to_guest` branch at `memory.c:1495-1499` and later checks `owner == d` in PV `get_page_from_l1e`), and `dom0` is PV64 (`!paging_mode_translate(dom0)`). Thus no untrusted domain currently runs as a translated `XSM_DM_PRIV` stub domain under default Qubes R4.3/R4.4, although Qubes patch `0610-libxl-Properly-suspend-stubdomains.patch` (`tools/libs/light/libxl_dom_suspend.c:100, 171`) already adds `LIBXL_DOMAIN_TYPE_PVH` stub domain handling.
- **Decisive observation for a lab test:**
  - In a test setup with a 2-vCPU PVH stub domain (`XEN_DOMCTL_set_target` pointing to an HVM guest `d`), have vCPU 0 call `XENMEM_acquire_resource(XENMEM_resource_ioreq_server)` while vCPU 1 calls `XEN_DMOP_destroy_ioreq_server` and another domain allocates pages concurrently; observe `set_foreign_p2m_entry` succeeding on an MFN whose `page_get_owner(mfn_to_page(mfn)) != d` (or add `ASSERT(page_get_owner(mfn_to_page(nfn)) == fd)` in x86 `set_foreign_p2m_entry` and observe the assertion fail).
- **Duplicate search:**
  - `git log -L 1379,1400:xen/common/memory.c` and `git log -L 1175,1182:xen/arch/x86/mm/p2m.c` in `/srv/qubes-lab/repos/xen` (`dev-qubes`): commit `4922caf1de` (`"xen/mm: Handle properly reference in set_foreign_p2m_entry() on Arm"`) removed `if ( paging_mode_translate(currd) && !is_hardware_domain(currd) ) return -EACCES;` from `acquire_resource` and added `const struct domain *fd` to `set_foreign_p2m_entry`, checking `get_page(page, fd)` on Arm (`xen/arch/arm/p2m.c:244`) while leaving `fd` unused on x86 (`xen/arch/x86/mm/p2m.c:1175`). Still unfixed at `dev-qubes` HEAD.
  - `xsa-history.tsv`: XSA-276 (`7c7f7e8fba01`) and XSA-334 (`42317dede5be`) touched `acquire_resource`, not this unlocked-MFN / missing-`fd`-check race.
  - Tracker grep (`/srv/qubes-lab/tracker`) for `_acquire_resource` / `acquire_resource` / `set_foreign_p2m_entry`: `EXP-U19-01` (`ioreq_server_alloc_pages` error cleanup) and Linux `privcmd_ioctl_mmap_resource` (`linux__xen-privcmd__e2e-2026-12-12`) are distinct bugs; no match for this defect.
- **Other tree (`r43`):**
  - `trees/r43/xen/common/memory.c:1229-1365` and `trees/r43/xen/arch/x86/mm/p2m.c` have the identical `_acquire_resource`, `acquire_resource`, and `set_foreign_p2m_entry` code.
- **Variants (`xenidx.py`):**
  - `xenidx.py similar r44:xen/common/memory.c:_acquire_resource` and `xenidx.py query --tree r44 "acquire resource returns MFN without page reference mapped via set_foreign_p2m_entry"`: checked the only other caller of `set_foreign_p2m_entry`, `p2m_add_foreign` (`xen/arch/x86/mm/p2m.c:1936-1984`), which holds a `get_page_from_gfn(fdom, ...)` reference across `set_foreign_p2m_entry` and drops it at `p2m.c:1983`, preventing reallocation during the call. Checked Arm `set_foreign_p2m_entry` (`xen/arch/arm/p2m.c:244`), which verifies `get_page(page, fd)` (though even on Arm, if a freed page were reallocated back to the *same* domain `fd` as a private RAM page, `get_page(page, fd)` would succeed after `_acquire_resource` dropped the resource lock!).
- **Qubes defaults for optional features/modes/parameters:**
  - Device-model stub domain type: `LIBXL_DOMAIN_TYPE_PV` (`!paging_mode_translate(currd)`) with `max_vcpus = 1`, hardcoded in `tools/libs/light/libxl_dm.c:2070, 2085` (not guest-modifiable).
  - `HVM_PARAM_ALTP2M` and nested HVM on stubdom: disabled by default, so `arch_acquire_resource_check` (`xen/arch/x86/mm/p2m-basic.c:224-226`) would return `true` if a stub domain were configured as `LIBXL_DOMAIN_TYPE_PVH`.
- **Ratings:**
  - `defect: high` — missing page reference across `_acquire_resource` combined with x86 `set_foreign_p2m_entry` ignoring `fd` allows cross-domain page UAF / arbitrary foreign page mapping for any translated `XSM_DM_PRIV` caller.
  - `trigger under Qubes defaults: low` — default Qubes stub domains are created as `LIBXL_DOMAIN_TYPE_PV` (`libxl_dm.c:2070`), which do not take the `paging_mode_translate(currd)` branch in `acquire_resource`.
