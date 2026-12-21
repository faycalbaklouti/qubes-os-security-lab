# Findings: X44-0122 (`xen/arch/x86/mm/p2m-pod.c:1-1445`, tree `r44`)

## LEAD X44-0122-01 | xen/arch/x86/mm/p2m-pod.c:773 | p2m_is_ram() in PoD zero-check accepts p2m_ioreq_server and p2m_ram_ro, causing BUG_ON host panic and ioreq entry_count leak

- **Attacker path:** Compromised PV64 stub domain targeting its non-passthrough HVM qube -> (1) registers an ioreq server and marks a 2 MiB-aligned contiguous RAM range as `p2m_ioreq_server` via `do_dm_op` (`xen/arch/x86/hvm/dm.c:508`) -> `set_mem_type` (`dm.c:267`) -> `p2m_change_type_one` (`p2m.c:821`); (2) ensures PoD debt (`entry_count > count`, either present by default when `maxmem > memory` or created via `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` -> `guest_physmap_mark_populate_on_demand`, `p2m-pod.c:1395`); (3) calls `do_memory_op(XENMEM_decrease_reservation)` (`memory.c:1610`) -> `p2m_pod_decrease_reservation` (`p2m-pod.c:697`) -> `decrease_reservation` (`p2m-pod.c:593`) -> `p2m_pod_zero_check_superpage` (`p2m-pod.c:721`). Also reached via `p2m_pod_demand_populate` (`1211`) -> `pod_eager_reclaim` (`1128`) -> `p2m_pod_zero_check_superpage` / `p2m_pod_zero_check` (`927`).
- **Attacker control and defect:** The stubdom controls `p2m_ioreq_server` placement (`XEN_DMOP_set_mem_type`), page contents (first 128 bytes zero, non-zero byte past offset 128), and the GFN passed to `XENMEM_decrease_reservation`. `p2m_is_ram(type)` (`asm/p2m.h:83-88,165`) returns true for `p2m_ioreq_server` and `p2m_ram_ro`:
  ```c
  // xen/arch/x86/mm/p2m-pod.c:773, 813, 884
  if ( !p2m_is_ram(type) )
      goto out;
  ...
  if ( p2m_set_entry(p2m, gfn, INVALID_MFN, PAGE_ORDER_2M,
                     p2m_populate_on_demand, p2m->default_access) )
      goto out;
  ...
  if ( reset && p2m_set_entry(p2m, gfn, mfn0, PAGE_ORDER_2M,
                              type0, p2m->default_access) )
  ```
  - `shown`: When the full zero check sets `reset = 1`, line 884 calls `p2m_set_entry(..., PAGE_ORDER_2M, p2m_ioreq_server, ...)` -> `atomic_write_ept_entry(..., level=1)` (`p2m-ept.c:45`) / `p2m_pt_set_entry(..., level=2)` (`p2m-pt.c:132`) -> `p2m_entry_modify(..., level=2)` (`asm/p2m.h:1050`), hitting `BUG_ON(level > 1 && (nt == p2m_ioreq_server || nt == p2m_map_foreign))` and panicking the host in release builds on both Intel EPT and AMD NPT.
  - `shown`: At line 813, replacing the L1 table of 512 `p2m_ioreq_server` entries with a 2 MiB PoD entry frees the L1 table via `ept_free_entry()` (`p2m-ept.c:229-245`) / `p2m_free_entry()` (`p2m-pt.c:190-206`) without calling `p2m_entry_modify()` on leaf entries, permanently leaking 512 in `p2m->ioreq.entry_count`.
  - `shown`: Reclaiming all-zero `p2m_ram_ro` or `p2m_ioreq_server` pages via `p2m_pod_zero_check_superpage` (`773`) or `p2m_pod_zero_check` (`927`) turns them into PoD entries that `p2m_pod_demand_populate` (`1238`) later maps as `p2m_ram_rw`.
- **Preconditions under Qubes defaults:** Any non-passthrough HVM qube with a PV64 stubdom (`# CONFIG_XSM is not set`, `has_arch_pdevs(d) == false`). No optional Xen cmdline flags required.
- **Decisive lab observation:** Xen host panic at `asm/p2m.h:1050` (`BUG_ON`) immediately after `XENMEM_decrease_reservation` targets a 4K GFN inside a partially-zero 2 MiB `p2m_ioreq_server` range while `pod.entry_count > pod.count`; or leaked non-zero `p2m->ioreq.entry_count` causing `hap_enable_log_dirty` / subsequent ioreq server mapping to fail with `-EBUSY` on an all-zero 2 MiB range.
- **Duplicate search:** Fixed upstream after 4.22.0 in `stable-4.22` commit `7c0d759cd9` (2026-12-10, "x86/PoD: replace p2m_is_ram() uses"; staging `ca76983599`). Still unfixed in `r44` (`4.22.0-1`), `r43` (`4.19.6-9`), and `/srv/qubes-lab/repos/xen` `dev-qubes` HEAD (`git log -L 770,890` last touched `aa60520cd3`, 2021-09-21). Not in `xsa-history.tsv`. Already in tracker as `patches/verified/xen-qemu/11327-08-xen-419-p2m-pod-and-superpage-ioreq-teardown.patch` (superseded draft `09-xen-419`, `RETRACTED-00f`).
- **r43 comparison:** Same code in `r43` (`xen/arch/x86/mm/p2m-pod.c:770,810,881,924`).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/mm/p2m-pod.c:p2m_pod_zero_check_superpage` returned `p2m_pod_zero_check` (same `p2m_is_ram()` issue at line 927), `pod_eager_reclaim`, `p2m_pod_offline_or_broken_hit`, `p2m_pod_demand_populate`, `p2m_pt_audit_p2m`; `xenidx.py query` returned `allow_p2m_type_change`, `p2m_set_ioreq_server`, `p2m_get_ioreq_server`, `is_ioreq_server_page`. Also verified `decrease_reservation:545,633` and `p2m_pod_emergency_sweep:1076` share the `p2m_is_ram()` check (and `decrease_reservation` lacks a `p2m_is_pageable()` filter).
- **Optional features / Qubes defaults:** PV64 Linux stubdom enabled by default for HVM qubes (`qubes/vm/qubesvm.py:2513`, `qubes-core-libvirt/0008-libxl-add-linux-stubdom-support.patch`); PoD enabled by default on non-PCI HVM qubes with `maxmem > memory` (`qubesvm.py:2488`, `templates/libvirt/xen.xml:10-19`, `xg_dom_x86.c:1369-1370`) and also activatable at runtime by the stubdom (`LEAD X44-0122-06`).
- **Ratings:** `defect: high` (unconditional release-build `BUG_ON` host panic and `ioreq.entry_count` corruption); `trigger under Qubes defaults: high` (directly triggerable by a compromised PV64 stubdom on any non-passthrough HVM qube).

---

## LEAD X44-0122-02 | xen/arch/x86/mm/p2m-pod.c:256 | Preemption check inside 2M superpage freeing loop leaks up to 511 pages on d->page_list

- **Attacker path:** Untrusted PoD-enabled HVM or non-hotplug PVH guest writes to its own `/local/domain/<domid>/memory/meminfo` (`qubesvm.py:3302-3305`) -> dom0 `qmemman` (`qubes/qmemman/systemstate.py:250`) -> `pyxc_domain_set_target_mem` (`tools/python/xen/lowlevel/xc/xc.c:1381`) -> `arch_memory_op(XENMEM_set_pod_target)` (`xen/arch/x86/mm.c:4944`) -> `p2m_pod_set_mem_target` (`p2m-pod.c:343`) -> `p2m_pod_set_cache_target(p2m, pod_target, 1)` (`p2m-pod.c:177`).
- **Attacker control and defect:** Guest drives `pod_target < p2m->pod.count` (via `LEAD X44-0122-03`) while `pod.super` is non-empty and `(pod.count - pod_target) > SUPERPAGE_PAGES`, entering the shrinking loop with `preemptible = 1`:
  ```c
  // xen/arch/x86/mm/p2m-pod.c:236-262
  page = p2m_pod_cache_get(p2m, order);
  ...
  for ( i = 0 ; i < (1UL << order) ; i++ )
  {
      if ( unlikely(!get_page(page + i, d)) )
      { ... goto out; }
      put_page_alloc_ref(page + i);
      put_page(page + i);

      if ( preemptible && pod_target != p2m->pod.count &&
           hypercall_preempt_check() )
      {
          ret = -ERESTART;
          goto out;
      }
  }
  ```
  - `shown`: `p2m_pod_cache_get(p2m, PAGE_ORDER_2M)` (`148-170`) removes the superpage from `pod.super`, subtracts 512 from `p2m->pod.count`, and puts all 512 pages onto `d->page_list`. When `hypercall_preempt_check()` fires at iteration `i < 511`, returning `-ERESTART` permanently orphans the remaining `511 - i` pages on `d->page_list` (still `PGC_allocated` and counted in `domain_tot_pages(d)`, but absent from both the P2M and the PoD cache until domain destruction).
  - `shown`: On hypercall continuation, `p2m_pod_set_mem_target` recomputes `populated = domain_tot_pages(d) - p2m->pod.count` including the leaked pages, lowering `pod_target = target - populated` further and compounding shrinkage.
- **Preconditions under Qubes defaults:** PoD-enabled HVM or non-hotplug PVH qube (`maxmem > memory`, no PCI passthrough), `qmemman` active (default), entering shrinking path via `LEAD X44-0122-03` with a pending softirq/preemption during the 512-page loop.
- **Decisive lab observation:** After `XENMEM_set_pod_target` returns via continuation while shrinking a 2 MiB PoD superpage, `domain_tot_pages(d)` exceeds `populated_p2m_pages + pod.count` by up to 511 pages per preemption event.
- **Duplicate search:** Unfixed in `r44`, `r43`, and `/srv/qubes-lab/repos/xen` HEAD (`git log -L 228,265` last touched `8553b17cc2`, 2021-12-06). Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **r43 comparison:** Identical code in `r43` (`p2m-pod.c:228-265`).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/mm/p2m-pod.c:p2m_pod_set_cache_target` and `query` returned `p2m_pod_empty_cache` (correctly preempts only after finishing all 512 pages of a superpage at line 391), `free_queued_pgtables`, `scrub_free_pages`, `hap_free_p2m_page`; none repeat mid-superpage preemption.
- **Optional features / Qubes defaults:** `qmemman` enabled by default (`qubes/qmemman/systemstate.py:250`); PoD enabled by default on non-PCI HVM qubes with `maxmem > memory` (`qubesvm.py:2488`, `xen.xml:10-19`). Guest cannot disable `qmemman` but triggers rebalances via `memory/meminfo`.
- **Ratings:** `defect: high` (clear mid-superpage preemption accounting/page-leak bug); `trigger under Qubes defaults: medium` (requires `LEAD X44-0122-03` plus preemption timing inside the 512-iteration loop; impact is domain-scoped memory leak / accounting drift).

---

## LEAD X44-0122-03 | xen/arch/x86/mm/p2m-pod.c:315 | Unlocked double read of domain_tot_pages(d) and entry_count clamp violate ASSERT(pod_target >= p2m->pod.count)

- **Attacker path:** Untrusted PoD-enabled HVM or non-hotplug PVH guest triggers `qmemman` (`memory/meminfo` -> `systemstate.py:250` -> `xc.c:1381` -> `arch_memory_op(XENMEM_set_pod_target)` at `xen/arch/x86/mm.c:4944` -> `p2m_pod_set_mem_target` at `p2m-pod.c:306`) while concurrently lowering `pod.entry_count` (`XENMEM_add_to_physmap`, `XENMEM_exchange`, or `GNTTABOP_map_grant_ref` -> `p2m.c:803,1143,1165`) or lowering `domain_tot_pages(d)` (`XENMEM_decrease_reservation`).
- **Attacker control and defect:** Guest controls `pod.entry_count` relative to `pod.count` and concurrently mutates `d->tot_pages` without `pod_lock`:
  ```c
  // xen/arch/x86/mm/p2m-pod.c:315-339
  populated = domain_tot_pages(d) - p2m->pod.count;
  ...
  if ( target < domain_tot_pages(d) )
      goto out;

  pod_target = target - populated;

  if ( populated > 0 && pod_target > p2m->pod.entry_count )
      pod_target = p2m->pod.entry_count;

  ASSERT( pod_target >= p2m->pod.count );
  ```
  - `shown`: When guest overwrites PoD entries so `0 < pod.entry_count < pod.count` (`p2m.c:803` does not shrink `pod.count`), lines 336-337 clamp `pod_target` to `p2m->pod.entry_count < p2m->pod.count`, violating `ASSERT(pod_target >= p2m->pod.count)` at line 339 (debug panic) and entering `p2m_pod_set_cache_target`'s shrinking loop with `preemptible=1` (`LEAD X44-0122-02`).
  - `shown`: `domain_tot_pages(d)` is read twice without `page_alloc_lock` (`315`, `327`). If a concurrent guest `XENMEM_decrease_reservation` reduces `tot_pages` between lines 315 and 327 so `tot2 <= target < tot1`, `pod_target = target - populated` falls below `pod.count` (tripping line 339 `ASSERT` / entering shrinking) or underflows unsigned `pod_target` if `target < populated` (clamped to `entry_count` when `populated > 0`).
- **Preconditions under Qubes defaults:** PoD-enabled HVM or non-hotplug PVH qube with `qmemman` active (`maxmem > memory`). Note Qubes ships `# CONFIG_DEBUG is not set`, so `ASSERT()` is compiled out in release builds; the release-build effect is unintended entry into the shrinking path (`LEAD X44-0122-02`) and miscomputed `pod_target`.
- **Decisive lab observation:** On a `CONFIG_DEBUG=y` build, `Assertion 'pod_target >= p2m->pod.count' failed` at `p2m-pod.c:339` when `XENMEM_set_pod_target` runs after `pod.entry_count` is driven below `pod.count` (or concurrently with `decrease_reservation`); on release builds, `pod.count` shrinks during a grow-only `XENMEM_set_pod_target` call.
- **Duplicate search:** Unfixed in `r44`, `r43`, and `/srv/qubes-lab/repos/xen` HEAD (`git log -L 310,348` last touched `58c227fcb2`, 2025-04-29). Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **r43 comparison:** Same bug in `r43` (`p2m-pod.c:315-343`; only line 341 differs: `cache_flush_permitted` vs `has_arch_io_resources`).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/mm/p2m-pod.c:p2m_pod_set_mem_target` and `query` returned `p2m_pod_get_mem_target` (properly takes `lock_page_alloc` around reading `domain_tot_pages(d)`), `domain_tot_pages`, `domain_adjust_tot_pages`, `domain_set_outstanding_pages`.
- **Optional features / Qubes defaults:** `CONFIG_DEBUG=n` in Qubes `xen/.config`; `qmemman` and HVM `use_memory_hotplug=False` enabled by default (`qubesvm.py:2488`, `systemstate.py:250`).
- **Ratings:** `defect: medium` (broken invariant and unlocked TOCTOU double-read); `trigger under Qubes defaults: medium` (reachable on default PoD-enabled qubes via `qmemman`, but `ASSERT` is inactive on release Qubes hypervisors).

---

## LEAD X44-0122-04 | xen/arch/x86/mm/p2m-pod.c:681 | Non-preemptible PoD cache drain under gfn_lock and pod_lock in decrease_reservation()

- **Attacker path:** Untrusted PoD-enabled HVM or non-hotplug PVH guest (or PV64 stubdom on any non-passthrough HVM qube) -> (1) builds large `pod.count` (present from boot or filled by stealing RAM via `decrease_reservation` while `entry_count > count`); (2) overwrites nearly all PoD GFNs via `XENMEM_add_to_physmap`, `XENMEM_exchange`, or `GNTTABOP_map_grant_ref` (`p2m.c:803,1143,1165`), driving `pod.entry_count` to 1 while `pod.count` remains large; (3) calls `do_memory_op(XENMEM_decrease_reservation)` (`memory.c:1610`) -> `decrease_reservation` (`memory.c:605`) -> `p2m_pod_decrease_reservation` (`p2m-pod.c:697`) -> `decrease_reservation` (`p2m-pod.c:510, 681`) on the last PoD GFN.
- **Attacker control and defect:** Guest controls the gap `p2m->pod.count - p2m->pod.entry_count` (up to the domain's full RAM allocation):
  ```c
  // xen/arch/x86/mm/p2m-pod.c:679-682
  if ( p2m->pod.entry_count < p2m->pod.count )
  {
      p2m_pod_set_cache_target(p2m, p2m->pod.entry_count, 0/*can't preempt*/);
  }
  ```
  - `shown`: `decrease_reservation()` holds both `gfn_lock(p2m)` (`p2m_lock`) and `pod_lock(p2m)` and calls `p2m_pod_set_cache_target(..., 0)` with preemption disabled, freeing the entire `pod.count` backlog in a single unpreemptible loop (`get_page` + `put_page_alloc_ref` + `put_page` per 4 KiB page).
  - `inferred`: For a multi-GiB HVM/PVH domain (hundreds of thousands of cached pages), freeing the entire cache without preemption stalls the pCPU and blocks all other vCPUs/hypercalls needing `p2m_lock` or `page_alloc_lock`, causing host scheduling stalls or watchdog DoS (note Qubes Xen cmdline omits `watchdog` by default).
- **Preconditions under Qubes defaults:** Any non-passthrough HVM qube with `maxmem > memory`, any non-hotplug PVH qube with `maxmem > memory`, or any non-passthrough HVM stubdom (via `LEAD X44-0122-06`).
- **Decisive lab observation:** Single 4K `XENMEM_decrease_reservation` hypercall stalls the host pCPU for the full duration needed to free all `pod.count` pages with zero continuations (`-ERESTART`), scaling linearly with `pod.count`.
- **Duplicate search:** Unfixed in `r44`, `r43`, and `/srv/qubes-lab/repos/xen` HEAD (`git log -L 675,686` last touched `6d187caae5`, 2021-10-20). Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **r43 comparison:** Identical code in `r43` (`p2m-pod.c:676-680`).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/mm/p2m-pod.c:decrease_reservation` and `query` returned `p2m_pod_decrease_reservation`, `common/memory.c:decrease_reservation`, `p2m_pod_demand_populate`, `p2m_teardown` (`p2m_teardown` runs during domain teardown and preempts via `hypercall_preempt_check`).
- **Optional features / Qubes defaults:** PoD enabled by default for non-PCI HVM qubes with `maxmem > memory` (`qubesvm.py:2488`, `xen.xml:10-19`); Xen `watchdog` cmdline option is off by default in Qubes.
- **Ratings:** `defect: high` (unbounded non-preemptible memory free under global `p2m_lock` + `pod_lock`); `trigger under Qubes defaults: high` (directly triggerable by an untrusted guest without stubdom compromise on default PoD-enabled qubes, or via stubdom on any non-PCI HVM qube).

---

## LEAD X44-0122-05 | xen/arch/x86/mm/p2m-pod.c:915 | Simultaneous 16-slot map_domain_page() mappings in p2m_pod_zero_check() exhaust 1-vCPU PV mapcache

- **Attacker path:** 1-vCPU PV64 stub domain maps or accesses a PoD GFN of its HVM target (`get_gfn(..., P2M_ALLOC)` via foreign mapping / `mmu_update` / `hvm_copy_from_guest_phys`) while `pod.count == 0` and `pod.max_guest` spans >= 16 RAM GFNs -> `ept_get_entry` (`p2m-ept.c:1064,1085`) / `p2m_pt_get_entry` (`p2m-pt.c:838,880,919`) -> `p2m_pod_demand_populate` (`p2m-pod.c:1218`) -> `p2m_pod_emergency_sweep` (`1083`) -> `p2m_pod_zero_check` (`p2m-pod.c:900`, `count = POD_SWEEP_STRIDE = 16`).
- **Attacker control and defect:** The stubdom controls PoD activation/exhaustion and runs as a 1-vCPU PV domain (mapcache capacity `MAPCACHE_VCPU_ENTRIES = 16` slots when mapcache is active):
  ```c
  // xen/arch/x86/mm/p2m-pod.c:915-955
  for ( i = 0; i < count; i++ )
  {
      ...
      map[i] = map_domain_page(mfns[i]);
  }
  for ( i = 0; i < count; i++ )
  {
      ...
      if ( p2m_set_entry(p2m, gfns[i], INVALID_MFN, PAGE_ORDER_4K,
                         p2m_populate_on_demand, p2m->default_access) )
  ```
  - `shown`: `p2m_pod_zero_check()` holds up to 16 `map_domain_page()` mappings simultaneously across `p2m_set_entry()` calls (which map additional page-table pages while callers also hold mappings). When the PV mapcache is active, exhausting all 16 slots hits `BUG_ON(idx >= dcache->entries)` at `xen/arch/x86/domain_page.c:147` and panics the host.
- **Preconditions under Qubes defaults:** Requires PV mapcache to be active. In Qubes release builds (`# CONFIG_DEBUG is not set`, `NDEBUG` defined), `domain_page.c:72,234` bypasses the PV mapcache unless `max_page > PFN_DOWN(__pa(HYPERVISOR_VIRT_END - 1))` (> 5 TiB RAM without `CONFIG_BIGMEM`) or `mem_hotplug` is enabled; on `CONFIG_DEBUG=y` builds, the mapcache is always active for PV domains.
- **Decisive lab observation:** Host `BUG_ON(idx >= dcache->entries)` panic at `xen/arch/x86/domain_page.c:147` when a 1-vCPU PV64 stubdom triggers `p2m_pod_emergency_sweep` on a debug hypervisor or > 5 TiB / `mem_hotplug` host.
- **Duplicate search:** **Fixed upstream post-4.22.0** in `/srv/qubes-lab/repos/xen` commit `41ddcfe808` (2026-10-29, "x86/PoD: map one page at a time in p2m_pod_zero_check()"; backported to `stable-4.22` as `47b8f2047c`). Still unfixed in `r44` (`4.22.0-1`) and `r43` (`4.19.6-9`). Recorded in tracker `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/stable-4.22-comparison-2026-12-15/stable-4.22-after-4.22.0.tsv:66`. Not in `xsa-history.tsv`.
- **r43 comparison:** Same unfixed 16-slot batch mapping in `r43` (`p2m-pod.c:912-995`).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/mm/p2m-pod.c:p2m_pod_zero_check` and `query` returned `p2m_pod_zero_check_superpage` (already maps one page at a time), `map_domain_page`, `mapcache_domain_init`, `mapcache_vcpu_init`.
- **Optional features / Qubes defaults:** Qubes PV64 stubdoms default to 1 vCPU (`libxl_dm.c`); Qubes `xen/.config` sets `# CONFIG_DEBUG is not set` (`NDEBUG` active) and `# CONFIG_BIGMEM is not set`, so standard <= 5 TiB hosts bypass PV mapcache unless `mem_hotplug` is active.
- **Ratings:** `defect: high` (confirmed host panic fixed upstream in `41ddcfe808`); `trigger under Qubes defaults: low` (release Qubes builds bypass PV mapcache below 5 TiB RAM).

---

## LEAD X44-0122-06 | xen/arch/x86/mm/p2m-pod.c:1399 | Stubdom reaches mark_populate_on_demand on live HVM domains with uncoalesced MAX_ORDER=18 non-preemptible loop

- **Attacker path:** Compromised PV64 stub domain (`curr_d->target == d`, `d != curr_d`) -> `do_memory_op(XENMEM_populate_physmap)` with `XENMEMF_populate_on_demand` (`xen/common/memory.c:1588-1613`, passing `xsm_memory_adjust_reservation(XSM_TARGET, curr_d, d)` at `1592`) -> `populate_physmap` (`memory.c:242,283-288`) -> `guest_physmap_mark_populate_on_demand` (`p2m-pod.c:1395`) -> `mark_populate_on_demand` (`p2m-pod.c:1320`).
- **Attacker control and defect:** Stubdom controls target `gpfn` and `extent_order` up to `MAX_ORDER` (`18`, bypassing `max_order(curr_d) = 9` at `memory.c:242`):
  ```c
  // xen/arch/x86/mm/p2m-pod.c:1399-1413
  unsigned long left = 1UL << order;
  unsigned int chunk_order = ffsl(gfn | left) - 1;
  ...
  do {
      rc = mark_populate_on_demand(d, gfn, chunk_order);
      left -= 1UL << chunk_order;
      gfn += 1UL << chunk_order;
  } while ( !rc && left );
  ```
  - `shown`: Neither `populate_physmap` nor `guest_physmap_mark_populate_on_demand` / `mark_populate_on_demand` checks `is_control_domain(curr_d)`, `d->creation_finished`, or `d->is_dying`, allowing a stubdom to activate PoD on any live non-passthrough HVM domain (even when configured with `maxmem == 0`) and unlock PoD attack paths (`LEAD X44-0122-01`, `LEAD X44-0122-04`).
  - `shown`: `chunk_order` is computed once before the loop; an odd `gfn` with `order = 18` yields `chunk_order = 0`, executing up to `2^18 = 262,144` non-preemptible `mark_populate_on_demand()` calls in one extent. An aligned `order = 18` call over a pre-shattered 4 KiB range also scans `262,144` entries inside `mark_populate_on_demand:1333-1352` continuously under `gfn_lock(p2m)`.
- **Preconditions under Qubes defaults:** Any non-passthrough HVM qube with a PV64 stubdom (`# CONFIG_XSM is not set`, `has_arch_pdevs(d) == false`).
- **Decisive lab observation:** Stubdom `XENMEM_populate_physmap(XENMEMF_populate_on_demand, order=18)` succeeds on a live non-PoD HVM target, raising `pod.entry_count` from 0 and running a single unpreemptible extent over 262,144 pages (prior `EXP-U4` lab run measured 51-59 ms on release builds, ~304 ms on debug).
- **Duplicate search:** Unfixed in `r44`, `r43`, and `/srv/qubes-lab/repos/xen` HEAD (`git log -L 1325,1416` last touched `58c227fcb2`, 2025-04-29). Not in `xsa-history.tsv`. **Already tracked and submitted** in `/srv/qubes-lab/tracker/proofs/xenproject__xen__pod-order-and-chunk/` (`EXP-U4-04`, RFC patch mailed via `JQ-MAIL-1513`).
- **r43 comparison:** Same defect in `r43` (`p2m-pod.c:1396-1417`; line 1406 uses `cache_flush_permitted` instead of `has_arch_io_resources`).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/mm/p2m-pod.c:guest_physmap_mark_populate_on_demand` and `query` returned `mark_populate_on_demand`, `populate_physmap`; also checked `p2m_pod_decrease_reservation` (`p2m-pod.c:694`), which uses the same one-shot `ffsl(gfn | left) - 1` pattern but is bounded by `max_order(curr_d) = 9` (512 iterations) at `memory.c:573`.
- **Optional features / Qubes defaults:** PV64 Linux stubdom enabled by default for HVM qubes (`qubesvm.py:2513`, `qubes-core-libvirt/0008`); `# CONFIG_XSM is not set` in `xen/.config`.
- **Ratings:** `defect: high` (unprivileged runtime PoD activation on live HVM domains plus missing chunk coalescing/preemption); `trigger under Qubes defaults: high` (directly reachable by any compromised non-PCI HVM stubdom; standalone latency impact is moderate, security impact is high as an enabler for `LEAD X44-0122-01`).

---

## LEAD X44-0122-07 | xen/arch/x86/mm/p2m-pod.c:734 | Early goto out before gfn_lock() calls unbalanced gfn_unlock() in p2m_pod_zero_check_superpage()

- **Attacker path:** Latent lock-imbalance path in `p2m_pod_zero_check_superpage()` (`p2m-pod.c:721`), called from `decrease_reservation` (`593`) and `pod_eager_reclaim` (`1128`).
- **Attacker control and defect:** If `gfn` is not superpage-aligned, line 735 jumps past `gfn_lock()` (line 745) directly to `out: gfn_unlock()` (line 892):
  ```c
  // xen/arch/x86/mm/p2m-pod.c:734-746, 891-893
  if ( !superpage_aligned(gfn_x(gfn)) )
      goto out;
  ...
  gfn_lock(p2m, gfn, SUPERPAGE_ORDER);
  ...
  out:
      gfn_unlock(p2m, gfn, SUPERPAGE_ORDER);
      return ret;
  ```
  - `shown`: Calling `p2m_pod_zero_check_superpage()` with a non-2M-aligned `gfn` executes `gfn_unlock` (`p2m_unlock`) without matching `gfn_lock`, corrupting the caller's recursive `p2m_lock` depth and releasing `p2m_lock` prematurely.
- **Preconditions under Qubes defaults:** Not currently reachable from either existing caller: `decrease_reservation:593` masks `gfn` with `~(SUPERPAGE_PAGES - 1)`, and `pod_eager_reclaim:1126-1128` reads entries recorded by `pod_eager_record(p2m, gfn_aligned, PAGE_ORDER_2M)` (`p2m-pod.c:1164,1254`).
- **Decisive lab observation:** N/A for live trigger (currently masked by callers); static inspection / unit call with unaligned `gfn` triggers `mm_write_unlock` recursion underflow / `ASSERT` failure.
- **Duplicate search:** Unfixed in `r44`, `r43`, and `/srv/qubes-lab/repos/xen` HEAD (`git log -L 730,746` last touched `d25ad8c88e`, 2017-10-02). Not in `xsa-history.tsv` or `/srv/qubes-lab/tracker`.
- **r43 comparison:** Identical code in `r43` (`p2m-pod.c:731-743,888-890`).
- **Variants:** `xenidx.py similar r44:xen/arch/x86/mm/p2m-pod.c:p2m_pod_zero_check_superpage` checked `p2m_pod_zero_check` and `p2m_pod_demand_populate`; neither has an unlock-before-lock goto.
- **Optional features / Qubes defaults:** None; latent code bug gated by caller alignment.
- **Ratings:** `defect: medium` (unbalanced lock/unlock on error exit); `trigger under Qubes defaults: low` (both current callers enforce 2M alignment).
