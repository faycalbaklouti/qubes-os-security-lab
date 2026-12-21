# Findings for Chunk X44-0135 (`xen/common/page_alloc.c:1485-2973`)

## LEAD X44-0135-01 | xen/common/page_alloc.c:1558 | free_heap_pages leaks node_need_scrub and poisons PGC_broken pages when freeing offlining pages with need_scrub

- **Path from the attacker to the line:**
  1. Domain crash or teardown of an HVM/PVH qube, PV64 stub domain, or driver domain (including immediately after a hardware MCE marks one of the domain's pages `PGC_state_offlining | PGC_broken`, or after dom0 marks an in-use guest page `PGC_state_offlining` via `XEN_SYSCTL_page_offline_op` and the guest subsequently exits, reboots, or crashes):
     - `domain_kill()` (`xen/common/domain.c:1187`) -> `domain_relinquish_resources()` (`xen/arch/x86/domain.c:2367`) -> `relinquish_memory()` (`xen/arch/x86/domain.c:2218`) -> `put_page()` (`xen/arch/x86/mm.c:2517-2536`) -> `free_domheap_page()` (`xen/include/xen/mm.h:146`) -> `free_domheap_pages()` (`xen/common/page_alloc.c:2741-2818`, where `d->is_dying` evaluates `scrub = true` at line 2801) -> `free_heap_pages(pg, order, true)` (`xen/common/page_alloc.c:1540-1645`, hitting lines 1555-1562, 1576-1580, and 1641-1642).
  2. Guest-triggered hypercall or teardown freeing a `PGC_xen_heap` page that had been marked `PGC_state_offlining`:
     - `xfree()` (`xen/common/xmalloc_tlsf.c:731`) or per-domain xenheap teardown (`free_xenheap_page` in `xen/include/xen/mm.h:95`) -> `free_xenheap_pages()` (`xen/common/page_alloc.c:2531-2547`, which unconditionally passes `need_scrub = true` at line 2546) -> `free_heap_pages(pg, order, true)` (`xen/common/page_alloc.c:1540-1645`).
  3. Guest voluntary memory release (`do_memory_op()` in `xen/common/memory.c:1465` -> `decrease_reservation()` -> `remove_page()` -> `put_page()` -> `free_domheap_pages()`) when `opt_scrub_domheap` or `scrub_debug` is enabled so `scrub` is `true` at `xen/common/page_alloc.c:2801-2802`.

- **What the attacker controls and what goes wrong:**
  - The guest controls when an in-use page it owns (which is in `PGC_state_offlining`, or `PGC_state_offlining | PGC_broken`) has its last reference dropped (by freeing the GFN via `XENMEM_decrease_reservation` / `XENMEM_remove_from_physmap` / `XENMEM_exchange` or by shutting down / crashing its domain so `d->is_dying` forces `need_scrub = true`).
  - In `mark_page_free()` and `free_heap_pages()` (`xen/common/page_alloc.c:1503-1515, 1553-1583, 1639-1645`):
    ```c
    /* xen/common/page_alloc.c:1503-1515 */
    switch ( pg->count_info & PGC_state )
    {
    case PGC_state_inuse:
        BUG_ON(pg->count_info & PGC_broken);
        pg->count_info = PGC_state_free;
        break;

    case PGC_state_offlining:
        pg->count_info = (pg->count_info & PGC_broken) |
                         PGC_state_offlined;
        pg_offlined = true;
        break;
    ```
    ```c
    /* xen/common/page_alloc.c:1553-1583, 1639-1645 */
    for ( i = 0; i < (1 << order); i++ )
    {
        if ( mark_page_free(&pg[i], mfn_add(mfn, i)) )
            pg_offlined = true;

        if ( need_scrub )
        {
            pg[i].count_info |= PGC_need_scrub;
            poison_one_page(&pg[i]);
        }
        ...
    }

    avail[node][zone] += 1 << order;
    total_avail_pages += 1 << order;
    if ( need_scrub )
    {
        node_need_scrub[node] += 1 << order;
        pg->u.free.first_dirty = 0;
    }
    ...
    page_list_add_scrub(pg, node, zone, order, pg->u.free.first_dirty);

    if ( pg_offlined )
        reserve_offlined_page(pg);
    ```
  - Meanwhile, `reserve_offlined_page()` (`xen/common/page_alloc.c:1245-1261`) removes every `PGC_state_offlined` page from the buddy lists and decrements `avail[node][zone]` and `total_avail_pages`, without clearing `PGC_need_scrub` or decrementing `node_need_scrub[node]`:
    ```c
    /* xen/common/page_alloc.c:1245-1261 */
    for ( cur_head = head; cur_head < head + ( 1UL << head_order); cur_head++ )
    {
        if ( !page_state_is(cur_head, offlined) )
            continue;

        avail[node][zone]--;
        ASSERT(total_avail_pages > 0);
        total_avail_pages--;

        page_list_add_tail(cur_head,
                           test_bit(_PGC_broken, &cur_head->count_info) ?
                           &page_broken_list : &page_offlined_list);

        count++;
    }
    ```
  - And `poison_one_page()` (`xen/common/page_alloc.c:811-823`), unlike `scrub_one_page()` (`xen/common/page_alloc.c:800`, `if ( unlikely(pg->count_info & PGC_broken) ) return;`), omits any `PGC_broken` check:
    ```c
    /* xen/common/page_alloc.c:811-823 */
    static void poison_one_page(struct page_info *pg)
    {
    #ifdef CONFIG_SCRUB_DEBUG
        uint64_t *ptr;

        if ( !scrub_debug )
            return;

        ptr = __map_domain_page(pg);
        *ptr = ~SCRUB_PATTERN;
        unmap_domain_page(ptr);
    #endif
    }
    ```
  - Consequences:
    - `shown`: **Permanent `node_need_scrub[node]` leak causing 100% idle-CPU spin and `heap_lock` contention.** `free_heap_pages()` increments `node_need_scrub[node]` for the offlined page (`1578`), and `reserve_offlined_page()` removes that page from `heap(node, zone, ...)` into `page_offlined_list` or `page_broken_list` without decrementing `node_need_scrub[node]` (`1245-1260`). Once background scrubbing finishes cleaning the remaining free buddies on `node`, `node_need_scrub[node]` remains permanently `>= 1` while every buddy on `heap(node, zone, order)` has `first_dirty == INVALID_DIRTY_IDX`. From that point on, `node_to_scrub()` (`xen/common/page_alloc.c:1282, 1309`) continuously reports `node`, `scrub_free_pages()` (`xen/common/page_alloc.c:1370-1483`) acquires `heap_lock`, walks all `NR_ZONES * (MAX_ORDER + 1)` lists (`41 * 21 = 861` list heads), finds zero dirty pages, releases `heap_lock`, and returns `true` (`node_to_scrub(false) != NUMA_NO_NODE` at line 1483). In `idle_loop()` (`xen/arch/x86/domain.c:169-176`), `!scrub_free_pages()` is permanently `false`, so idle host CPUs never enter `pm_idle()` / C-states and spin indefinitely on `heap_lock`.
    - `shown`: **Hypervisor ring-0 write to `PGC_broken` RAM when `scrub_debug` is active.** When `pg[i]` has `PGC_broken` set and `scrub_debug` is `true` (`CONFIG_SCRUB_DEBUG=y` booted with `bootscrub=on`), `free_heap_pages()` invokes `poison_one_page(&pg[i])` (`1561`), which maps `pg[i]` and writes `~SCRUB_PATTERN` directly to the hardware-broken page without checking `PGC_broken`.
    - `inferred`: **Host MCE crash on `PGC_broken` write.** On x86 hardware where writing or evicting a cache line backed by uncorrected poisoned DRAM raises an unrecoverable Machine Check Exception in ring 0, the unguarded write in `poison_one_page()` can crash the whole host during guest teardown after an otherwise contained guest MCE.
    - `shown`: **Re-onlining does not recover the leaked scrub count.** If dom0 later re-onlines a non-broken offlined page via `online_page()` (`xen/common/page_alloc.c:1844-1865`), `online_page()` calls `free_heap_pages(pg, 0, false)`, where `mark_page_free()` overwrites `pg->count_info = PGC_state_free` (`1507`), clearing the stale `PGC_need_scrub` bit while leaving `node_need_scrub[node]` permanently elevated.

- **Preconditions under Qubes defaults:**
  - Applies to any HVM, PVH, PV64 stub domain, or driver domain freeing a page in `PGC_state_offlining` when `need_scrub` is `true` (which holds automatically on domain exit/crash `d->is_dying` in `free_domheap_pages` at `xen/common/page_alloc.c:2801`, or on any `free_xenheap_pages` call at `2546`).
  - However, entering `PGC_state_offlining` requires an earlier `offline_page()` call (`xen/common/page_alloc.c:1707-1809`). Under Qubes defaults (`# CONFIG_XSM is not set`, dummy XSM policy in `xen/include/xsm/dummy.h`), `offline_page()` is reachable only from:
    1. Hardware Machine Check memory-error recovery `mc_memerr_dhandler()` (`xen/arch/x86/cpu/mcheck/mcaction.c:53`), which calls `offline_page(mfn, 1, &status)` when hardware reports a memory error on a guest page; or
    2. Dom0 `do_sysctl()` -> `XEN_SYSCTL_page_offline_op` (`xen/common/sysctl.c:213`, gated by `xsm_sysctl(XSM_PRIV)` at `sysctl.c:45`).
  - An untrusted qube, stub domain, or driver domain cannot initiate `offline_page()` on its own without a hardware MCE or dom0 offline request.
  - For the `poison_one_page()` write to `PGC_broken` memory, `scrub_debug` must also be `true`, which requires `bootscrub=on` (`bootscrub=1`) on the Xen command line (`xen/common/page_alloc.c:2409-2411, 2432-2434`); under Qubes' default `BOOTSCRUB_IDLE`, `scrub_debug` remains `false`.
  - Unestablished items: none.

- **Decisive observation for a lab test:**
  - On a test host running Xen, offline one in-use page owned by a throwaway guest domain from dom0 (`XEN_SYSCTL_page_offline_op` / `xen-hptool mem-offline`), verifying the page enters `PG_OFFLINE_PENDING` (`PGC_state_offlining`), and then shut down or destroy that guest domain so `free_domheap_pages()` frees the page with `d->is_dying == true` (`scrub = true`). After idle scrubbing settles, invoke Xen debug key `'H'` (`xl debug-keys H` -> `dump_heap` at `xen/common/page_alloc.c:2898-2903`) and inspect `xl dmesg` and host CPU idle residency: `dump_heap` permanently prints `Node <n> has 1 unscrubbed pages` despite zero dirty pages remaining on the heap lists, and idle CPUs spin in `scrub_free_pages()` instead of entering `pm_idle()`.

- **Duplicate search:**
  - Upstream `git log -L 1545,1650:xen/common/page_alloc.c` in `/srv/qubes-lab/repos/xen` (`QubesOS/xen` `dev-qubes`, `4.23-unstable` `HEAD` at `d7bf1b8ea2`): bug is still present and unfixed in `4.23-unstable`.
  - `xsa-history.tsv`: checked all 9 XSAs touching `xen/common/page_alloc.c` (`XSA-100`, `XSA-231`, `XSA-241`, `XSA-245`, `XSA-282`, `XSA-287`, `XSA-364`, `XSA-385`, `XSA-511`); none cover `PGC_state_offlining`, `reserve_offlined_page`, `node_need_scrub`, or `poison_one_page`.
  - Tracker search (`grep -rn` across `/srv/qubes-lab/tracker` on `aws` for `free_heap_pages`, `reserve_offlined_page`, `node_need_scrub`, and `poison_one_page`, plus `earlier-reviews.tsv`): no existing advisory, finding, or open submission covers this defect.

- **Comparison with `r43`:**
  - `trees/r43/xen/common/page_alloc.c:1459-1555` (`free_heap_pages`) and `1089-1183` (`reserve_offlined_page`) contain the identical code and defect (`mark_page_free` at `1474`, `pg[i].count_info |= PGC_need_scrub` and `poison_one_page(&pg[i])` at `1477-1481`, `node_need_scrub[node] += 1 << order` at `1488`, and `reserve_offlined_page(pg)` at `1552` without decrementing `node_need_scrub[node]`). `poison_one_page()` in `r43` likewise lacks a `PGC_broken` check.

- **Variants checked (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/common/page_alloc.c:free_heap_pages -k 15` and `xenidx.py query --tree r44 "increment node_need_scrub or set PGC_need_scrub on offlined or broken page" -k 15`:
    - `offline_page` (`1707-1809`), `mark_page_offline` (`1654-1680`), `reserve_heap_page` (`1682-1705`), `reserve_offlined_page` (`1161-1262`): found a same-mechanism dom0/MCE-only variant when `offline_page()` offlines an already-free page on the buddy heap that still has `PGC_need_scrub` set (`PGC_state_free | PGC_need_scrub`): `mark_page_offline()` transitions it directly to `PGC_state_offlined` (preserving `PGC_need_scrub`), and `reserve_heap_page()` -> `reserve_offlined_page()` removes it from the buddy heap without clearing `PGC_need_scrub` or decrementing `node_need_scrub[node]` (and `mark_page_offline()` mutates `pg->count_info` before `reserve_offlined_page()` calls `check_and_stop_scrub(head)`, racing with `scrub_free_pages()`'s non-atomic `pg[i].count_info &= ~PGC_need_scrub` at `1408`).
    - `scrub_one_page` (`796-809`) vs `poison_one_page` (`811-823`) vs `check_one_page` (`825-839`): `scrub_one_page` checks `if ( unlikely(pg->count_info & PGC_broken) ) return;` at `800`; `poison_one_page` lacks that check; `check_one_page` only runs on allocated pages (`1126, 2110`) which cannot be `PGC_broken`.
    - `alloc_heap_pages` (`973-1158`): properly counts and subtracts `dirty_cnt` from `node_need_scrub[node]` (`1118-1143`) on both scrubbed and `MEMF_no_scrub` allocations.
    - `scrub_free_pages` (`1361-1484`), `scrub_continue` (`1344-1359`), `node_to_scrub` (`1273-1336`), `check_and_stop_scrub` (`841-858`), `page_list_add_scrub` (`767-782`): verified `dirty_cnt` subtraction matches cleared `PGC_need_scrub` bits on normal free buddies and confirmed `scrub_free_pages` loops endlessly when `node_need_scrub[node] > 0` with no dirty buddies left.
    - `free_xenheap_pages` (`2483-2491` not-built; `2531-2547` built) and `free_domheap_pages` (`2741-2823`): callers that pass `need_scrub = true` into `free_heap_pages`.
    - `init_heap_pages` (`1946-2015`), `_init_heap_pages` (`1902-1944`), `init_xenheap_pages` (`2448-2465`), `smp_scrub_heap_pages` (`2210-2261`), `transfer_pages_to_heap` (`xen/arch/x86/x86_64/mm.c:1122-1140`): boot and dom0 `XENPF_mem_hotadd` paths operating on newly added memory (never `PGC_state_offlining`).
    - `free_color_heap_page` (`2046-2057`, `!CONFIG_LLC_COLORING` not-built on x86_64): ignores `need_scrub` parameter completely on colored pages (ARM-only dead code on x86_64).
    - `p2m_pod_offline_or_broken_replace` (`xen/arch/x86/mm/p2m-pod.c:468-487`): called by `offline_page()` (`1775`) on PoD cache pages; calls `free_domheap_page(p)` which feeds into `free_heap_pages()` if `scrub` is set (or when the domain is dying).

- **Optional features, modes and parameters and their Qubes defaults:**
  - `CONFIG_SCRUB_DEBUG`: `y` in Qubes `xen/.config` (`trees/r44/xen/.config:124`, `trees/r43/xen/.config`); compiled into Xen, not changeable by a guest.
  - `bootscrub` Xen command-line option (`opt_bootscrub`, `xen/common/page_alloc.c:209-239`): defaults to `BOOTSCRUB_IDLE` in Xen source and is not overridden by `qubes-vmm-xen/xen.spec.in` (`769-779`) or the default Qubes `xen_commandline` (`console=vga,com1 com1=115200,8n1 noreboot dom0_mem=min:1024M dom0_mem=max:4096M ucode=scan smt=off gnttab_max_frames=2048 gnttab_max_maptrack_frames=4096`). Thus `scrub_debug` remains `false` at runtime unless the host admin sets `bootscrub=on` (`bootscrub=1`); not changeable by a guest.
  - `scrub-domheap` Xen command-line option (`opt_scrub_domheap`, `xen/common/page_alloc.c:249-250`): defaults to `false` and is not set in `qubes-vmm-xen/xen.spec.in` or Qubes GRUB/EFI defaults; not needed for the `d->is_dying` (`free_domheap_pages:2801`) or `free_xenheap_pages` (`2546`) paths; not changeable by a guest.
  - `CONFIG_XSM`: disabled (`# CONFIG_XSM is not set` in `xen/.config`), so `xen/include/xsm/dummy.h` restricts `XEN_SYSCTL_page_offline_op` (`XSM_PRIV`) to dom0; not changeable by a guest.
  - Hardware MCE memory-error handler (`mc_memerr_dhandler` in `xen/arch/x86/cpu/mcheck/mcaction.c:53`): enabled by default in Qubes x86_64 Xen (`mce` defaults to enabled in `xen/arch/x86/cpu/mcheck/mce.c`), triggered only by hardware machine-check events and not controllable by a guest.

- **Ratings:**
  - `defect: high` — `free_heap_pages()` unconditionally marks `PGC_state_offlined` pages with `PGC_need_scrub`, calls `poison_one_page()` without `scrub_one_page()`'s `PGC_broken` guard, and increments `node_need_scrub[node]` while `reserve_offlined_page()` removes the offlined pages from the heap without decrementing `node_need_scrub[node]`, permanently breaking `scrub_free_pages()` termination on that NUMA node.
  - `trigger under Qubes defaults: low` — No untrusted qube, PV64 stub domain, or driver domain can place a page into `PGC_state_offlining` by itself; reaching the defective path under Qubes defaults requires a prior hardware MCE on a guest page (`mc_memerr_dhandler`) or a dom0 `XEN_SYSCTL_page_offline_op` call, followed by domain teardown or page release.
