# X44-0134 Findings (`xen/common/page_alloc.c:1-1484`)

## LEAD X44-0134-01 | xen/common/page_alloc.c:1106 | alloc_heap_pages() zeroes u.free.need_tlbflush under MEMF_no_tlbflush so populate_physmap() skips safety TLB flushes

- **Path from attacker to defect:**
  1. Attacker (64-bit PV stub domain `S`) establishes a writable L1 PTE to its own page `P` via `do_mmu_update()` (`xen/arch/x86/mm.c:4013`) -> `mod_l1_entry()` (`xen/arch/x86/mm.c:2152`), caches the writable translation in its pCPU hardware TLB, then clears the L1 PTE via `do_mmu_update()` -> `mod_l1_entry()` (`xen/arch/x86/mm.c:2249-2257`) -> `put_page_from_l1e()` (`xen/arch/x86/mm.c:1235-1237`) -> `_put_page_type()` (`xen/arch/x86/mm.c:2857`, sets `tlbflush_timestamp` with no TLB flush; `do_mmu_update()` does not set `flush_linear_pt` for `PGT_l1_page_table` at `xen/arch/x86/mm.c:4144-4146`).
  2. `S` frees `P` via `do_memory_op(XENMEM_decrease_reservation)` (`xen/common/memory.c:1291, 1419`) -> `decrease_reservation()` (`xen/common/memory.c:618`) -> `guest_remove_page()` (`xen/common/memory.c:535, 550`, where `guest_physmap_remove_page()` returns `0` immediately for `!paging_mode_translate(S)` at `xen/arch/x86/mm/physmap.c:61-62`) -> `put_page_alloc_ref()` / `put_page()` -> `free_domheap_pages()` (`xen/common/page_alloc.c:2817`) -> `free_heap_pages()` (`xen/common/page_alloc.c:1556`) -> `mark_page_free()` (`xen/common/page_alloc.c:1526-1528`), which sets `P->u.free.need_tlbflush = true` and `page_set_tlbflush_timestamp(P)` without flushing `S`'s pCPU TLB.
  3. On another pCPU, dom0 (or a stub domain building its target prior to unpause) populates RAM for a newly created domain `D` (`!D->creation_finished`) via `do_memory_op(XENMEM_populate_physmap)` -> `populate_physmap()` (`xen/common/memory.c:246-256`, setting `a->memflags |= MEMF_no_tlbflush`, and lines `346-358`, calling `alloc_domheap_pages(d, a->extent_order, memflags)`) -> `alloc_domheap_pages()` (`xen/common/page_alloc.c:2702, 2706`) -> `alloc_heap_pages()` (`xen/common/page_alloc.c:1102-1106`).

- **What the attacker controls and what goes wrong:**
  - `S` controls which pages it frees into the per-node/zone buddy freelist while retaining live writable translations to those MFNs in its pCPU's hardware TLB (`lstar_enter` at `xen/arch/x86/x86_64/entry.S:314-316` and `restore_all_guest` at `entry.S:193-195` do not reload `%cr3` when `d->arch.pv.xpti` is `false`, and when `xpti` is `true` with `PCID`, `get_pcid_bits()` at `xen/arch/x86/include/asm/pv/domain.h:49-50` sets `X86_CR3_NOFLUSH`).
  - In `alloc_heap_pages()` (`xen/common/page_alloc.c:1102-1107`):
    ```c
        if ( !(memflags & MEMF_no_tlbflush) )
            accumulate_tlbflush(&need_tlbflush, &pg[i],
                                &tlbflush_timestamp);

        init_free_page_fields(&pg[i]);
    ```
    and in `init_free_page_fields()` (`xen/common/page_alloc.c:966-970`, with `PGT_TYPE_INFO_INITIALIZER` defined as `0` at `page_alloc.c:175-176`):
    ```c
    static void init_free_page_fields(struct page_info *pg)
    {
        pg->u.inuse.type_info = PGT_TYPE_INFO_INITIALIZER;
        page_set_owner(pg, NULL);
    }
    ```
    In `struct page_info` (`xen/arch/x86/include/asm/mm.h:152-197`), `u.inuse.type_info` and `u.free.need_tlbflush` occupy the same `8`-byte `union u`. When `MEMF_no_tlbflush` is set by `populate_physmap()` (`xen/common/memory.c:246-256`), `alloc_heap_pages()` skips `accumulate_tlbflush()` at line `1102` and immediately zeroes `pg[i].u.inuse.type_info` at line `1106`, overwriting `pg[i].u.free.need_tlbflush` with `false` (`0`).
  - Back in `populate_physmap()` (`xen/common/memory.c:399-404, 420-421`):
    ```c
                if ( unlikely(a->memflags & MEMF_no_tlbflush) )
                {
                    for ( j = 0; j < (1U << a->extent_order); j++ )
                        accumulate_tlbflush(&need_tlbflush, &page[j],
                                            &tlbflush_timestamp);
                }
    ...
    out:
        if ( need_tlbflush )
            filtered_flush_tlb_mask(tlbflush_timestamp);
    ```
    `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`) tests `if ( page->u.free.need_tlbflush && ... )`. Because `page[j].u.free.need_tlbflush` was already zeroed at `page_alloc.c:1106` (and remains `0` after `assign_page()` at `memory.c:392`, which touches only `count_info`, `_domain`, and `list`), `need_tlbflush` is always `false`.
  - **Consequences:**
    1. `shown`: `filtered_flush_tlb_mask(tlbflush_timestamp)` at `xen/common/memory.c:421` never executes during `populate_physmap()` for a domain with `!d->creation_finished`. Neither `guest_physmap_add_page()` nor `domain_unpause_by_systemcontroller()` -> `arch_domain_creation_finished()` (`xen/common/domain.c:1721-1737`, `xen/arch/x86/domain.c:1106-1110`) flushes remote pCPU TLBs (`cpu_online_map`). Any pCPU running `S` without an intervening flushing `%cr3` reload retains a live writable hardware TLB entry to `D`'s newly populated RAM pages across `D`'s build and unpause (cross-domain memory read/write).
    2. `shown`: If `populate_physmap()` with `!d->creation_finished` preempts while scrubbing and stashes the unassigned allocation via `stash_allocation()` (`xen/common/memory.c:387`), and that stashed extent is subsequently freed unassigned (`memory.c:180`, `memory.c:214`, or `domain_pending_scrub_free()` in `xen/common/domain.c:641`) or `assign_page()` fails (`memory.c:392-394`), `free_domheap_pages()` -> `mark_page_free()` (`xen/common/page_alloc.c:1526`) evaluates `pg->u.free.need_tlbflush = (page_get_owner(pg) != NULL)` as `false` (because `init_free_page_fields()` cleared `owner` to `NULL` without performing the deferred TLB flush). The page returns to the free buddy list with `need_tlbflush == false`, so subsequent allocations without `MEMF_no_tlbflush` also skip `filtered_flush_tlb_mask()`.

- **Preconditions under Qubes defaults:**
  - Attacker runs in a 64-bit PV domain (`CONFIG_PV=y`); under Qubes OS defaults, every HVM qube (`sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs) has a PV64 Linux device-model stub domain (`<qube>-dm`).
  - At least 2 active pCPUs so `S`'s vCPU can stay scheduled on one pCPU while dom0 runs `XENMEM_populate_physmap` to construct a new qube `D` on another pCPU.
  - Does not require `CONFIG_XSM`, `scrub-domheap`, `bootscrub=on`, or multiple vCPUs in the stub domain (`libxl` gives stub domains `max_vcpus = 1` at `tools/libs/light/libxl_dm.c:2085`).
  - What could not be established from static review alone: the typical duration `S`'s single vCPU remains uninterrupted by a context switch on a pCPU under Qubes' default Credit2 scheduler during concurrent `qvm-start` domain construction on dom0.

- **Decisive observation for a lab test:**
  - Instrument or check `perfc` / trace / printk around `populate_physmap()` (`xen/common/memory.c:402, 420`) when allocating pages previously freed by a domain (`mark_page_free` having set `u.free.need_tlbflush = true`), and observe that `page[j].u.free.need_tlbflush` is always `0` at `memory.c:402` and `filtered_flush_tlb_mask()` at `memory.c:421` is never invoked; or observe from a test PV64 stub domain pinned/running on one pCPU without flushing its local TLB after `mmu_update` + `XENMEM_decrease_reservation` whether reading its unmapped virtual address reads the bytes dom0 writes into a newly created domain's physmap on another pCPU.

- **Duplicate search:**
  - **Upstream `git log` (`/srv/qubes-lab/repos/xen`, `4.23-unstable`):** `bbb17f6f1273` (`2016-09-20`, *"move TLB-flush filtering out into populate_physmap during vm creation"*) introduced `if ( !(memflags & MEMF_no_tlbflush) ) accumulate_tlbflush(...)` right above `pg[i].u.inuse.type_info = 0;`, which `1aee91fe9824` (`2024-02-01`) refactored into `init_free_page_fields(&pg[i])`. Upstream commit `ed7e656e6c18` (`2026-08-04`, `XSA-511` / `CVE-2026-79603`, *"xen/page_alloc: ensure TLB flush is done ahead of page scrubbing"*) incidentally removed `MEMF_no_tlbflush` and moved unconditional `accumulate_tlbflush()` + `filtered_flush_tlb_mask()` back into `alloc_heap_pages()` without noting that `MEMF_no_tlbflush` had been non-functional due to the `union u` overwrite.
  - **`xsa-history.tsv` and Qubes patch queues:** `xsa-history.tsv` lists `XSA-511:ed7e656e6c18(+6)`, which is **absent** from both `meta/r44/patches.tsv` (`qubes-vmm-xen` `main` `4.22.0-1`) and `meta/r43/patches.tsv` (`qubes-vmm-xen` `release4.3` `4.19.6-9`).
  - **Public tracker (`/srv/qubes-lab/tracker`):** No prior finding reports the `init_free_page_fields()` / `u.inuse.type_info` overwrite of `u.free.need_tlbflush`. Prior audit notes `EXP-U24-ver/SUMMARY.md:19` (`xsa-table-549.md:511`) and `EXP-U68/covered-clean.md:37,87` explicitly marked `XSA-511` inapplicable to Qubes (`affected: false` in `sec-xsa.yml`, assuming `XSA-511` only affected `xsm=silo` + `scrub-domheap`) and marked `populate_physmap()` clean without noticing that `MEMF_no_tlbflush` skips all safety TLB flushes during domain creation on default Qubes builds.

- **Comparison with `r43`:**
  - `trees/r43` (`Xen 4.19.6-9`) has the identical defect: `alloc_heap_pages()` skips `accumulate_tlbflush()` under `MEMF_no_tlbflush` and calls `init_free_page_fields(&pg[i])` (`trees/r43/xen/common/page_alloc.c:1041-1045`), and `populate_physmap()` sets `a->memflags |= MEMF_no_tlbflush` (`trees/r43/xen/common/memory.c:175-185`) and calls `accumulate_tlbflush(&need_tlbflush, &page[j], &tlbflush_timestamp)` on the already-zeroed `u.free.need_tlbflush` field (`trees/r43/xen/common/memory.c:285-290, 306-307`). (In `r43`, `populate_physmap()` does not use `MEMF_keep_scrub` / `stash_allocation()`, so Consequence 1 is present identically in `r43` while Consequence 2 is specific to `r44`.)

- **Variants checked (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/common/page_alloc.c:alloc_heap_pages -k 15` and `xenidx.py query --tree r44 "initialize page_info union type_info overwriting free page need_tlbflush before accumulate_tlbflush" -k 15`, plus `grep -rn 'MEMF_no_tlbflush\|init_free_page_fields\|need_tlbflush'`:
    - `xen/common/page_alloc.c:alloc_color_heap_page` (`2059-2120`, outside chunk): has the identical `if ( !(memflags & MEMF_no_tlbflush) ) accumulate_tlbflush(...); init_free_page_fields(pg);` pattern at lines `2098-2101` (`llc_coloring_enabled` is off by default on x86 Qubes; `# CONFIG_LLC_COLORING is not set`).
    - `xen/common/page_alloc.c:prepare_staticmem_pages` (`3009-3056`, outside chunk): has `if ( !(memflags & MEMF_no_tlbflush) ) accumulate_tlbflush(...); ... init_free_page_fields(&pg[i]);` at lines `3030-3039` (`# CONFIG_STATIC_MEMORY is not set` on x86; callers pass `memflags = 0`).
    - `xen/common/memory.c:populate_physmap` (`229-427`, outside chunk): sole caller setting `MEMF_no_tlbflush` and reading `u.free.need_tlbflush` after `alloc_domheap_pages()`.
    - `xen/common/memory.c:get_stashed_allocation` (`191-227`) & `xen/common/domain.c:domain_pending_scrub_free` (`636-646`): free unassigned `MEMF_keep_scrub` pages via `free_domheap_pages()`, producing Consequence 2 above.
    - `xen/arch/x86/mm.c:_put_page_type` (`2786-2892`), `_put_final_page_type` (`2746-2783`), `set_tlbflush_timestamp` (`576-587`), `get_page_type` (`3156-3164`): `tlbflush_timestamp` lives in a separate union from `u`, and `_get_page_type` checks `tlbflush_timestamp` directly against `d->dirty_cpumask` (`mm.c:3050-3053`) without using `u.free.need_tlbflush`.
    - `xen/common/grant_table.c:gnttab_flush_tlb` (`430-434`): flushes `d->dirty_cpumask` directly.

- **Optional features, modes, and parameters:**
  - `CONFIG_PV=y` (`trees/r44/xen/.config`): enabled in Qubes x86 builds; PV64 stub domains are created by `libxl__spawn_stub_dm()` with `LIBXL_DOMAIN_TYPE_PV` and `max_vcpus = 1` (`trees/r44/tools/libs/light/libxl_dm.c:2070, 2082, 2085`), not guest-modifiable.
  - `xpti` (`opt_xpti_domu`, `xen/arch/x86/spec_ctrl.c:382-401`): defaults to `0` (`disabled`) on all AMD/Hygon CPUs and all Intel CPUs with `X86_FEATURE_RDCL_NO` (confirmed live on Qubes R4.3.2 bare metal: `XPTI (64-bit PV only): Dom0 disabled, DomU disabled (with PCID)`), and defaults to `1` on older Intel CPUs without `RDCL_NO`. Even when `xpti` is `1`, `d->arch.pv.pcid` is enabled by default when hardware supports `PCID`+`INVPCID` (`xen/arch/x86/pv/domain.c`) and uses `X86_CR3_NOFLUSH` (`xen/arch/x86/include/asm/pv/domain.h:49`), keeping guest PCID TLB entries across hypercalls. Not guest-modifiable.
  - `smt=off` (`GRUB_CMDLINE_XEN_DEFAULT` in Qubes dom0): leaves all physical cores online as separate pCPUs; not guest-modifiable.

- **Ratings:**
  - `defect: high` — `init_free_page_fields()` unconditionally overwrites `pg[i].u.free.need_tlbflush` with `0` whenever `MEMF_no_tlbflush` is passed to `alloc_heap_pages()`, rendering `populate_physmap()`'s deferred TLB flush check at `xen/common/memory.c:399-421` dead code.
  - `trigger under Qubes defaults: high` — PV64 device-model stub domains run by default for `sys-net`, `sys-usb`, and all HVM qubes, can free self-owned pages with un-flushed writable pCPU TLB entries via `do_mmu_update` + `XENMEM_decrease_reservation`, and every new qube start in Qubes invokes `XENMEM_populate_physmap` while `!d->creation_finished` without requiring any non-default Xen boot flag or `XSM` setting.

## LEAD X44-0134-02 | xen/common/page_alloc.c:1402 | scrub_free_pages() and alloc_heap_pages() scrub or check freed pages before flushing stale PV TLB entries

- **Path from attacker to defect:**
  1. Attacker (64-bit PV stub domain `S`) maps either a target HVM domain `H`'s page writable (`do_mmu_update` with `foreigndom = H` -> `mod_l1_entry`, `xen/arch/x86/mm.c:2176-2257`) or its own page writable, caches the writable translation in its pCPU hardware TLB, and clears its L1 PTE via `do_mmu_update` -> `mod_l1_entry` (`xen/arch/x86/mm.c:2249-2257`) without flushing its pCPU TLB.
  2. The page is freed with `need_scrub == true` via `free_domheap_pages()` (`xen/common/page_alloc.c:2801-2817`, where `scrub = d->is_dying || mem_paging_enabled(d) || scrub_debug || opt_scrub_domheap` — true under stock Qubes defaults when `H->is_dying` during target HVM teardown, or on every `S` `XENMEM_decrease_reservation` when `bootscrub=on` or `scrub-domheap=true`) -> `free_heap_pages()` (`xen/common/page_alloc.c:1556-1579`, setting `PGC_need_scrub`, `u.free.need_tlbflush = true`, `tlbflush_timestamp`, and `node_need_scrub[node] += 1 << order`).
  3. Either:
     - Path A (idle scrubber on another pCPU): `idle_loop()` (`xen/arch/x86/domain.c:169`) -> `scrub_free_pages()` (`xen/common/page_alloc.c:1361-1484`, specifically `scrub_one_page(&pg[i], true)` and `pg[i].count_info &= ~PGC_need_scrub` at lines `1402-1408`), followed by a later allocation in `alloc_heap_pages()` (`xen/common/page_alloc.c:1126`, calling `check_one_page(&pg[i])`, or returning the un-rescrubbed page after line `1147`); or
     - Path B (synchronous scrub on allocation on another pCPU): `do_memory_op(XENMEM_increase_reservation | XENMEM_populate_physmap | XENMEM_exchange)` -> `alloc_domheap_pages()` (`xen/common/page_alloc.c:2702, 2706`) -> `alloc_heap_pages()` (`xen/common/page_alloc.c:1111-1147`).

- **What the attacker controls and what goes wrong:**
  - `S` retains a stale writable hardware TLB entry on its pCPU to a freed frame that requires scrubbing, and writes non-zero bytes (not equal to `SCRUB_PATTERN`, `0` in release builds at `xen/include/xen/scrub.h:10`) through that stale TLB entry while or after the frame is scrubbed.
  - In `scrub_free_pages()` (`xen/common/page_alloc.c:1400-1409, 1463-1466`):
    ```c
                    if ( test_bit(_PGC_need_scrub, &pg[i].count_info) )
                    {
                        scrub_one_page(&pg[i], true);
                        pg[i].count_info &= ~PGC_need_scrub;
                        dirty_cnt++;
                        cnt += 100; /* scrubbed pages add heavier weight. */
                    }
    ...
                if ( i >= (1U << order) - 1 )
                {
                    page_list_del(pg, &heap(node, zone, order));
                    page_list_add_scrub(pg, node, zone, order, INVALID_DIRTY_IDX);
                }
    ```
    `scrub_free_pages()` never checks `pg[i].u.free.need_tlbflush` and never calls `filtered_flush_tlb_mask()` before calling `scrub_one_page()` and clearing `PGC_need_scrub`.
  - Similarly, in `alloc_heap_pages()` (`xen/common/page_alloc.c:1111-1148`):
    ```c
        if ( first_dirty != INVALID_DIRTY_IDX ||
             (scrub_debug && !(memflags & MEMF_no_scrub)) )
        {
            bool cold = d && d != current->domain;

            if ( !(memflags & MEMF_no_scrub) )
            {
                for ( i = 0; i < (1U << order); i++ )
                {
                    if ( test_and_clear_bit(_PGC_need_scrub, &pg[i].count_info) )
                    {
                        scrub_one_page(&pg[i], cold);
                        dirty_cnt++;
                    }
                    else
                        check_one_page(&pg[i]);
                }
            }
            ...
        }

        if ( need_tlbflush )
            filtered_flush_tlb_mask(tlbflush_timestamp);
    ```
    Both `scrub_one_page(&pg[i], cold)` (line `1122`) and `check_one_page(&pg[i])` (line `1126`) execute **before** `filtered_flush_tlb_mask(tlbflush_timestamp)` (line `1147`), where `check_one_page()` (`xen/common/page_alloc.c:825-839`, compiled in because `CONFIG_SCRUB_DEBUG=y` in `xen/.config`) executes:
    ```c
        if ( !scrub_debug )
            return;

        ptr = __map_domain_page(pg);
        for ( i = 0; i < PAGE_SIZE / sizeof (*ptr); i++ )
            BUG_ON(ptr[i] != SCRUB_PATTERN);
        unmap_domain_page(ptr);
    ```
  - **Consequences:**
    1. `shown`: Any page freed with `need_scrub = true` (including pages of a dying target HVM domain `H->is_dying` foreign-mapped by its PV64 stub domain `S` under stock Qubes settings, or pages freed under `scrub-domheap` / `bootscrub=on`) can be modified by `S` through its stale writable TLB entry **after** `scrub_one_page()` zeroes the page and clears `PGC_need_scrub`, and before `alloc_heap_pages()` flushes TLBs at line `1147`, handing dirty attacker-written memory to the next domain that allocates the page (bypassing hypervisor scrubbing / cross-domain covert channel).
    2. `shown`: Because `CONFIG_SCRUB_DEBUG=y` is enabled in Qubes' `xen/.config`, whenever `scrub_debug` is active (`bootscrub=on` at `xen/common/page_alloc.c:2410`), a write through `S`'s stale TLB entry after `scrub_free_pages()` clears `PGC_need_scrub` causes the next `alloc_heap_pages()` call on that page to hit `BUG_ON(ptr[i] != SCRUB_PATTERN)` in `check_one_page()` (`page_alloc.c:836, 1126`) ahead of `filtered_flush_tlb_mask()` (`page_alloc.c:1147`), crashing the Xen host.

- **Preconditions under Qubes defaults:**
  - Attacker runs in a 64-bit PV stub domain `S` on at least a 2-pCPU host (same PV64 TLB persistence across hypercalls as `X44-0134-01`).
  - For Consequence 1 under stock Qubes defaults (`bootscrub=idle`, `opt_scrub_domheap=false`): `S` must unmap a writable foreign mapping to its target HVM domain `H`'s page without flushing its local TLB, and `H` must enter `H->is_dying = true` (`free_domheap_pages` sets `scrub = true` at `page_alloc.c:2801`) while `S`'s vCPU is still running on a pCPU before dom0 destroys `S`.
  - For Consequence 2 (`check_one_page()` host `BUG_ON`): requires `bootscrub=on` (or `bootscrub=1` / `bootscrub`) on the Xen command line so `scrub_heap_pages()` sets `scrub_debug = true` (`page_alloc.c:2410`); under Qubes' default `opt_bootscrub = BOOTSCRUB_IDLE`, `scrub_debug` remains `false`.
  - What could not be established from static review alone: the exact wall-clock window between target HVM `domain_kill(H)` (`H->is_dying = true`, `relinquish_memory`) and stub domain `domain_pause`/`domain_kill(S)` during HVM crash/shutdown handling in `libxl` / `libvirt` on Qubes OS.

- **Decisive observation for a lab test:**
  - Under default Qubes boot parameters (`bootscrub=idle`), have a test PV64 stub domain map a page of its target HVM domain writable, touch it, clear the L1 PTE without a TLB flush, trigger target HVM destruction while the stub domain vCPU stays scheduled on its pCPU writing a distinctive non-zero marker through the stale virtual address, and check whether a subsequent order-0 `alloc_domheap_pages` allocation (with `MEMF_no_scrub` clear) returns the page containing the non-zero marker despite `d->is_dying` scrubbing. (With `bootscrub=on`, observe Xen hit `Xen BUG at common/page_alloc.c:836` in `check_one_page()`.)

- **Duplicate search:**
  - **Upstream `git log` (`/srv/qubes-lab/repos/xen`, `4.23-unstable`):** Fixed upstream in commit `ed7e656e6c18c1f5e6c7d0332fdaa8eeeee1b24e` (`2026-08-04`, `XSA-511` / `CVE-2026-79603`, *"xen/page_alloc: ensure TLB flush is done ahead of page scrubbing"*), and on `stable-4.19` as `6dd278418c`, by adding `accumulate_tlbflush()` + `filtered_flush_tlb_mask()` before `scrub_one_page()` in `scrub_free_pages()` and moving `filtered_flush_tlb_mask()` ahead of the scrub/`check_one_page()` block in `alloc_heap_pages()` and `alloc_color_heap_page()`.
  - **`xsa-history.tsv` and Qubes patch queues:** Listed in `xsa-history.tsv` as `XSA-511:ed7e656e6c18(+6)`, and verified **absent** from both `trees/r44` (`qubes-vmm-xen` `main` `4.22.0-1`, `meta/r44/patches.tsv`) and `trees/r43` (`qubes-vmm-xen` `release4.3` `4.19.6-9`, `meta/r43/patches.tsv`).
  - **Public tracker (`/srv/qubes-lab/tracker`):** `EXP-U24-ver/SUMMARY.md:19` (`xsa-table-549.md:511`) and `EXP-U68/covered-clean.md:37,87` noted `XSA-511` is absent in Qubes builds and classified it as inapplicable (`# CONFIG_XSM is not set` / needs `scrub-domheap`), overlooking both the `d->is_dying` foreign-mapped target HVM path under stock Qubes defaults and the `CONFIG_SCRUB_DEBUG=y` `check_one_page()` host `BUG_ON` under `bootscrub=on`.

- **Comparison with `r43`:**
  - `trees/r43` (`Xen 4.19.6-9`) has the identical unfixed code in both `alloc_heap_pages()` (`trees/r43/xen/common/page_alloc.c:1050-1075`, running `scrub_one_page()` and `check_one_page()` before `filtered_flush_tlb_mask()` at line `1075`) and `scrub_free_pages()` (`trees/r43/xen/common/page_alloc.c:1321-1329`, calling `scrub_one_page()` and clearing `PGC_need_scrub` with no TLB flush), and `trees/r43/xen/.config` likewise sets `CONFIG_SCRUB_DEBUG=y`.

- **Variants checked (`xenidx.py`):**
  - Ran `xenidx.py similar r44:xen/common/page_alloc.c:scrub_free_pages -k 15` and `xenidx.py query --tree r44 "scrub free page or check_one_page before flushing stale guest TLB entries" -k 15`:
    - `xen/common/page_alloc.c:alloc_color_heap_page` (`2059-2120`, outside chunk): same ordering defect at lines `2105-2115` (`scrub_one_page` / `check_one_page` before `filtered_flush_tlb_mask`; fixed in upstream `ed7e656e6c18`; LLC coloring off by default).
    - `xen/common/page_alloc.c:smp_scrub_heap_pages` (`2210-2261`, outside chunk) and `scrub_heap_pages` (`2284-2412`, outside chunk): `__init` boot-time scrubbers run before any guest domain exists.
    - `xen/common/memory.c:populate_physmap` (`369-421`, outside chunk): deferred pre-creation scrubbing loop at `memory.c:374-390` also runs `scrub_one_page(&page[j], true)` before `filtered_flush_tlb_mask()` at `memory.c:421` (which is itself skipped due to `X44-0134-01`).
    - `xen/common/page_alloc.c:unprepare_staticmem_pages` (`2951-2973`, outside chunk): `# CONFIG_STATIC_MEMORY is not set` on x86.

- **Optional features, modes, and parameters:**
  - `CONFIG_SCRUB_DEBUG=y` (`trees/r44/xen/.config` and `trees/r43/xen/.config`): compiled into Qubes Xen hypervisor packages; not guest-modifiable.
  - `bootscrub` (`opt_bootscrub`, `xen/common/page_alloc.c:209, 2410, 2422-2437`): defaults to `BOOTSCRUB_IDLE` (`Scrubbing Free RAM in background`, confirmed in `GRUB_CMDLINE_XEN_DEFAULT` on Qubes R4.3.2 bare metal), leaving `scrub_debug == false` unless an administrator passes `bootscrub=on` / `bootscrub=1` on the Xen command line; not guest-modifiable.
  - `scrub-domheap` (`opt_scrub_domheap`, `xen/common/page_alloc.c:249-250, 2802`): defaults to `false` in Xen and is not set in Qubes' `GRUB_CMDLINE_XEN_DEFAULT`; not guest-modifiable.
  - `d->is_dying` scrubbing (`xen/common/page_alloc.c:2801`): unconditionally active in Qubes defaults whenever any domain is destroyed or crashes.

- **Ratings:**
  - `defect: high` — Both `scrub_free_pages()` and `alloc_heap_pages()` scrub (and under `scrub_debug`, `BUG_ON`-check) freed pages prior to evicting stale PV64 writable TLB entries (confirmed upstream as `XSA-511` / `CVE-2026-79603` and unpatched in both Qubes `r44` and `r43`).
  - `trigger under Qubes defaults: medium` — Under stock Qubes boot parameters (`bootscrub=idle`, `scrub-domheap=false`), `scrub_debug` is off (so `check_one_page()` `BUG_ON` requires non-default `bootscrub=on`), and triggering `PGC_need_scrub` on a page with a stale PV64 stub domain writable TLB entry requires racing target HVM teardown (`H->is_dying == true`) before `libxl` pauses/destroys the companion stub domain.
