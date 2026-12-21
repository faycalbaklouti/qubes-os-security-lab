# Findings — X44-0179

## LEAD X44-0179-01 | xen/arch/x86/include/asm/flushtlb.h:27 | tlbflush_current_time() returns 0 during clock wrap, causing accumulate_tlbflush() to skip TLB flushes on page reallocation

- **Path from attacker to the line**:
  1. An untrusted PV64 domain (in Qubes OS defaults, a PV64 Linux stub domain such as `sys-net-dm` or `sys-usb-dm`) maps a writable page `pg`, accesses it to load a writable entry into its pCPU's TLB, clears the L1 PTE via `HYPERVISOR_mmu_update` without issuing a TLB flush, and frees `pg` via `HYPERVISOR_memory_op(XENMEM_decrease_reservation)`:
     - `xen/common/memory.c:356` (`decrease_reservation`) -> `guest_remove_page()` -> `put_page()` -> `free_domheap_pages()` (`xen/common/page_alloc.c:2818`) -> `free_heap_pages()` (`page_alloc.c:1555`) -> `mark_page_free()` (`page_alloc.c:1526-1528`), which sets `pg->u.free.need_tlbflush = true` and calls `page_set_tlbflush_timestamp(pg)` (`xen/arch/x86/include/asm/flushtlb.h:47`), recording `pg->tlbflush_timestamp = tlbflush_current_time()` (a non-zero value in `1..0xffffffff`, e.g. `0xffffffff`). No TLB flush is performed on the pCPU holding the stale writable entry.
  2. `tlbflush_clock` ticks to `0xffffffff` and wraps to `0` on any pCPU (driven by normal context switches in `switch_cr3_cr4()` at `xen/arch/x86/flushtlb.c:121`, or accelerated by a PV64 guest issuing `HYPERVISOR_mmuext_op(MMUEXT_TLB_FLUSH_LOCAL)` -> `flush_tlb_local()` -> `do_tlb_flush()` at `flushtlb.c:89`):
     - `pre_flush()` (`xen/arch/x86/flushtlb.c:41-61`) executes `cmpxchg(&tlbflush_clock, 0xffffffff, 0)` and calls `raise_softirq(NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ)` (line 57).
     - Until that pCPU executes `do_softirq()` -> `new_tlbflush_clock_period()` (`xen/arch/x86/smp.c:297-309`), completes `flush_mask(&allbutself, FLUSH_TLB)` (line 304), and executes `tlbflush_clock++` (line 308), `tlbflush_clock` remains `0` and remote CPUs have not yet been flushed.
  3. During this `tlbflush_clock == 0` window, another pCPU reallocates `pg` via any of:
     - `alloc_xenheap_pages()` (`xen/common/page_alloc.c:2521`, passing `MEMF_no_scrub`) -> `alloc_domheap_pages()` (`page_alloc.c:2706`) -> `alloc_heap_pages()` (`page_alloc.c:1103`),
     - `alloc_domheap_pages()` -> `alloc_heap_pages()` (`page_alloc.c:1103`),
     - `populate_physmap()` (`xen/common/memory.c:402`, when `MEMF_no_tlbflush` is set),
     - `alloc_color_heap_page()` (`page_alloc.c:2099`) or `alloc_staticmem_pages()` (`page_alloc.c:3031`).
  4. `accumulate_tlbflush(&need_tlbflush, &pg[i], &tlbflush_timestamp)` (`xen/include/xen/mm.h:602-614`) calls `tlbflush_current_time()` (`xen/arch/x86/include/asm/flushtlb.h:27-31`), receives `0`, evaluates `pg[i].tlbflush_timestamp <= 0` as false, leaves `need_tlbflush == false`, and `alloc_heap_pages()` (`page_alloc.c:1146`) skips `filtered_flush_tlb_mask()`.

- **What the attacker controls and what goes wrong**:
  - `xen/arch/x86/include/asm/flushtlb.h:27-31`:
    ```c
    static inline uint32_t tlbflush_current_time(void)
    {
        /* Returning 0 from tlbflush_current_time will always force a flush. */
        return tlb_clk_enabled ? tlbflush_clock : 0;
    }
    ```
  - `xen/arch/x86/include/asm/flushtlb.h:56-71`:
    ```c
    static inline bool NEED_FLUSH(u32 cpu_stamp, u32 lastuse_stamp)
    {
        u32 curr_time = tlbflush_current_time();
        /*
         * Two cases:
         *  1. During a wrap, the clock ticks over to 0 while CPUs catch up. For
         *     safety during this period, we force a flush if @curr_time == 0.
         *  2. Otherwise, we look to see if @cpu_stamp <= @lastuse_stamp.
         *     To detect false positives because @cpu_stamp has wrapped, we
         *     also check @curr_time. If less than @lastuse_stamp we definitely
         *     wrapped, so there's no need for a flush (one is forced every wrap).
         */
        return ((curr_time == 0) ||
                ((cpu_stamp <= lastuse_stamp) &&
                 (lastuse_stamp <= curr_time)));
    }
    ```
  - `xen/include/xen/mm.h:602-614`:
    ```c
    static inline void accumulate_tlbflush(bool *need_tlbflush,
                                           const struct page_info *page,
                                           uint32_t *tlbflush_timestamp)
    {
        if ( page->u.free.need_tlbflush &&
             page->tlbflush_timestamp <= tlbflush_current_time() &&
             (!*need_tlbflush ||
              page->tlbflush_timestamp > *tlbflush_timestamp) )
        {
            *need_tlbflush = true;
            *tlbflush_timestamp = page->tlbflush_timestamp;
        }
    }
    ```
  - `flushtlb.h:29` and `NEED_FLUSH()` (`flushtlb.h:61-68`) rely on `curr_time == 0` meaning "clock wrap in progress (or clock disabled): always force a flush." `accumulate_tlbflush()` (`mm.h:607`) instead checks only `page->tlbflush_timestamp <= tlbflush_current_time()`, omitting the `curr_time == 0` case.
  - Consequences:
    - (`shown`) Whenever `tlbflush_clock == 0` (the wrap window between `pre_flush()` at `flushtlb.c:53` and `tlbflush_clock++` at `smp.c:308`), `tlbflush_current_time()` returns `0`, so `page->tlbflush_timestamp <= 0` is false for every free page whose timestamp is in `1..0xffffffff`. `accumulate_tlbflush()` therefore fails to set `*need_tlbflush = true`, `init_free_page_fields(&pg[i])` (`page_alloc.c:1106`) clears `u.free.need_tlbflush`, and `filtered_flush_tlb_mask()` (`page_alloc.c:1146`) is never called for those pages.
    - (`inferred`) Because `alloc_xenheap_pages()` calls `alloc_domheap_pages(NULL, order, memflags | MEMF_no_scrub)` (`page_alloc.c:2521`), a page freed by a PV64 stub domain just before the wrap can be returned immediately as a Xen heap page (or as another domain's page via `alloc_domheap_pages()` / `populate_physmap()`) while the stub domain's pCPU still holds a live stale writable TLB entry pointing to that MFN until `new_tlbflush_clock_period()`'s `FLUSH_TLB` IPI reaches it, enabling cross-domain or Xen-heap memory read/write during the wrap window. (Note: when `tlb_clk_enabled == false`, `page_set_tlbflush_timestamp()` returns early leaving `page->tlbflush_timestamp == 0`, so `0 <= 0` still evaluates true and the bug does not trigger in nested Xen with assisted TLB flush.)

- **Preconditions under Qubes defaults**:
  - Bare-metal x86 host (`tlb_clk_enabled == true`, the default at `xen/arch/x86/flushtlb.c:31`; only cleared in `xen/arch/x86/guest/hypervisor.c:46` when running under a parent hypervisor offering assisted TLB flush).
  - An untrusted PV64 guest on the host — present by default in Qubes OS on every HVM qube as its PV64 Linux stub domain (`sys-net-dm`, `sys-usb-dm`, etc., `CONFIG_PV=y` in Qubes `xen/.config`).
  - `tlbflush_clock` must reach `0xffffffff` and wrap to `0` (`2^32` global TLB flushes / CR3 switches), and the page reallocation must occur in the window between `pre_flush()` setting `tlbflush_clock = 0` and `new_tlbflush_clock_period()` completing `flush_mask(&allbutself, FLUSH_TLB)` and setting `tlbflush_clock = 1`.
  - What could not be established from source review alone: the exact maximum achievable `tlbflush_clock` wrap time on typical Qubes bare-metal hardware and the exact wall-clock width of the `tlbflush_clock == 0` window under contention (especially when the wrapping pCPU executes higher-priority softirqs `TIMER_SOFTIRQ`/`RCU_SOFTIRQ`/`SCHEDULE_SOFTIRQ` ahead of `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ`, or when another pCPU delays the flush IPI).

- **Decisive observation for a lab test**:
  - On a bare-metal x86 Xen host (or with `tlbflush_clock` initialized close to `0xffffffff` via an instrumented debug build, or after driving `2^32` flushes), free a PV64-owned page `pg` (so `pg->u.free.need_tlbflush == 1` and `pg->tlbflush_timestamp == 0xffffffff`) while keeping a stale writable TLB mapping to `pg` on pCPU B; advance `tlbflush_clock` to `0` on pCPU C before `new_tlbflush_clock_period()` delivers the flush IPI to pCPU B; reallocate `pg` on pCPU D via `alloc_heap_pages()`. Observe that `need_tlbflush` remains `false` (no `filtered_flush_tlb_mask()` call, `need_flush_tlb_flush` perfc not incremented) and pCPU D receives `pg` before pCPU B's TLB is flushed. After fixing `accumulate_tlbflush()` to force `*need_tlbflush = true` when `curr_time == 0`, observe that `filtered_flush_tlb_mask()` runs synchronously and flushes pCPU B before `alloc_heap_pages()` returns `pg`.

- **Duplicate search**:
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): identical code in `xen/arch/x86/include/asm/flushtlb.h:27-31` (last changed by `c2b4e23fdd` "x86/tlb: allow disabling the TLB clock", 2020) and `xen/include/xen/mm.h:590-602` (unchanged since `80943aa40e` "replace tlbflush check and operation with inline functions", 2016). Not fixed upstream.
  - `xsa-history.tsv`: `flushtlb.h` lists `XSA-154` (`dff593c7b6eb`), `XSA-241` (`23a183607a42`, stale timestamp on write in `page_set_tlbflush_timestamp`), and `XSA-494` (`622c9a5ba95d`, `pgtable_vcpu` tracking). None addressed `accumulate_tlbflush()` skipping flushes when `tlbflush_current_time() == 0`.
  - Tracker grep (`/srv/qubes-lab/tracker`): 0 matching leads or advisories (only an unrelated `variants/raw.tsv` embedding hit for `X44-0030-01`).

- **Comparison with `r43`**:
  - Identical code in `r43`: `xen/arch/x86/include/asm/flushtlb.h:27-31` and `xen/include/xen/mm.h:591-603` have the exact same defect.

- **Variants checked**:
  - `xenidx.py similar r44:xen/arch/x86/include/asm/flushtlb.h:tlbflush_current_time -k 15` and `xenidx.py query --tree r44 "tlbflush_timestamp compared against tlbflush_clock or tlbflush_current_time on wrap" -k 15`:
    - Checked `NEED_FLUSH` (`flushtlb.h:56-71`): safe — explicitly includes `(curr_time == 0) || ...`.
    - Checked `tlbflush_filter` (`flushtlb.h:77-88`): delegates to `NEED_FLUSH`, safe.
    - Checked `page_set_tlbflush_timestamp` (`flushtlb.h:33-49`): IRQ-bracketed, safe.
    - Checked `set_tlbflush_timestamp` (`arch/x86/mm.c:576-587`) and `_get_page_type` (`arch/x86/mm.c:3053`): calls `tlbflush_filter()` directly without `accumulate_tlbflush()`, safe.
    - Checked `map_domain_page` (`arch/x86/domain_page.c:106,153`): calls `NEED_FLUSH()` directly, safe.
    - Checked all four callers of `accumulate_tlbflush`: `page_alloc.c:1103` (`alloc_heap_pages`), `page_alloc.c:2099` (`alloc_color_heap_page`), `page_alloc.c:3031` (`alloc_staticmem_pages`), and `memory.c:402` (`populate_physmap`) — all four inherit this exact bug from `accumulate_tlbflush()`.
    - Checked `pre_flush` (`flushtlb.c:41-61`) and `new_tlbflush_clock_period` (`smp.c:297-309`): the `tlbflush_clock = 0` transition before `flush_mask` is what exposes the bug in `accumulate_tlbflush()`.

- **Optional features/modes/parameters**:
  - `tlb_clk_enabled`: defaults to `true` (`xen/arch/x86/flushtlb.c:31`), only disabled when Xen itself runs nested under another hypervisor with assisted TLB flush (`xen/arch/x86/guest/hypervisor.c:46`). Bare-metal Qubes OS always runs with `tlb_clk_enabled == true`. Guest cannot change it.
  - PV64 stub domains (`CONFIG_PV=y` in Qubes `xen/.config`): enabled by default for HVM qubes in `qubes-core-admin/templates/libvirt/xen.xml:196-202` (`type="stubdom-linux"`). Guest cannot change domain type.
  - `opt_pcid` (`xen/arch/x86/pv/domain.c:60`, default `PCID_XPTI`) and XPTI: with PCID active or XPTI inactive, returning from hypercalls does not flush PV64 guest TLB entries, preserving stale entries even on a 1-vCPU stub domain. Guest cannot change `opt_pcid`.

- **Ratings**:
  - `defect: high` — clear, direct contract break between `tlbflush_current_time()` / `NEED_FLUSH()` (`0` means force flush during clock wrap) and `accumulate_tlbflush()` (`page->tlbflush_timestamp <= 0` skips the flush for every non-zero page timestamp), causing omitted TLB flushes on reallocated pages.
  - `trigger under Qubes defaults: medium` — all required defaults hold on bare-metal Qubes OS (PV64 stub domains and `tlb_clk_enabled == true`), but triggering requires wrapping the 32-bit `tlbflush_clock` (`2^32` ticks) and reallocating the target page during the `tlbflush_clock == 0` window before `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` completes.

---

## LEAD X44-0179-02 | xen/arch/x86/include/asm/iocap.h:43 | ioports_deny_access() calls memory_type_changed(d) only when !cache_flush_permitted(d), which memory_type_changed() immediately skips

- **Path from attacker to the line**:
  1. A PV64 stub domain (holding `XSM_DM_PRIV` for its target HVM domain `d` and previously granted I/O port permissions on `[fmp, fmp + np - 1]`) calls `HYPERVISOR_domctl(XEN_DOMCTL_ioport_mapping, add_mapping = 0)` -> `do_domctl()` -> `arch_do_domctl()` (`xen/arch/x86/domctl.c:695-785`):
     - Line 712: passes `xsm_ioport_mapping(XSM_DM_PRIV, d, fmp, fmp + np - 1, 0)`.
     - Line 719: passes `ioports_access_permitted(currd, fmp, fmp + np - 1)`.
     - Line 776: calls `ioports_deny_access(d, fmp, fmp + np - 1)` (`xen/arch/x86/include/asm/iocap.h:38-48`).
     - (Dom0 also reaches `ioports_deny_access()` via `XEN_DOMCTL_ioport_permission` at `domctl.c:255`, and `iomem_deny_access()` via `XEN_DOMCTL_iomem_permission` at `common/domctl.c:421`.)
  2. In `ioports_deny_access()` (`xen/arch/x86/include/asm/iocap.h:41-45`), removing the last permitted I/O port range causes `cache_flush_permitted(d)` to become `false` (when `d` has no IOMEM caps and no assigned PCI devices). For a domain with `!is_iommu_enabled(d)`, line 43 evaluates true and calls `memory_type_changed(d)` (`xen/arch/x86/hvm/mtrr.c:789-810`).
  3. Line 791 of `xen/arch/x86/hvm/mtrr.c` immediately checks `if ( cache_flush_permitted(d) && ... )`, which is guaranteed `false`, and returns without calling `p2m_memory_type_changed(d)`.

- **What the attacker controls and what goes wrong**:
  - `xen/arch/x86/include/asm/iocap.h:38-48`:
    ```c
    static inline int ioports_deny_access(struct domain *d, unsigned long s,
                                          unsigned long e)
    {
        int ret = rangeset_remove_range(d->arch.ioport_caps, s, e);

        if ( !ret && !is_iommu_enabled(d) && !cache_flush_permitted(d) )
            /* See comment in iomem_deny_access(). */
            memory_type_changed(d);

        return ret;
    }
    ```
  - `xen/arch/x86/hvm/mtrr.c:789-793`:
    ```c
    void memory_type_changed(struct domain *d)
    {
        if ( cache_flush_permitted(d) &&
             d->vcpu && d->vcpu[0] && p2m_memory_type_changed(d) &&
    ```
  - `xen/arch/x86/mm/p2m-ept.c:508-517`:
    ```c
        /*
         * Conditional must be kept in sync with the code in
         * {iomem,ioports}_{permit,deny}_access().
         */
        if ( type != p2m_mmio_direct && !is_iommu_enabled(d) &&
             !cache_flush_permitted(d) )
        {
            *ipat = true;
            return X86_MT_WB;
        }
    ```
  - Consequences:
    - (`shown`) The `memory_type_changed(d)` call at `xen/arch/x86/include/asm/iocap.h:45` (and identically in `xen/include/xen/iocap.h:46`, `iomem_deny_access()`) is unconditionally dead inside `memory_type_changed()`: the caller invokes it only when `!cache_flush_permitted(d)`, while `memory_type_changed()` executes `p2m_memory_type_changed(d)` only when `cache_flush_permitted(d)` is true.
    - (`inferred`) When a non-IOMMU Intel EPT HVM domain has its last I/O port or IOMEM capability revoked after having mapped RAM with guest-chosen non-WB cacheability (`UC`/`WC`, `ipat = 0`), existing EPT entries are never invalidated to re-evaluate `epte_get_entry_emt()` back to forced-WB (`X86_MT_WB`, `ipat = 1`), leaving stale non-WB cacheability active until unrelated EPT updates occur.

- **Preconditions under Qubes defaults**:
  - Intel EPT HVM domain (`p2m_memory_type_changed` is only populated for EPT, `p2m-ept.c:1228`).
  - `!is_iommu_enabled(d)` (no IOMMU enabled for the domain) AND the domain previously had I/O port or IOMEM capabilities granted (so `cache_flush_permitted(d)` was true) and then all such capabilities were revoked while the domain remained running.
  - Under Qubes OS defaults, PCI passthrough driver domains (`sys-net`, `sys-usb`) require IOMMU support (`qubes-core-admin/qubes/vm/qubesvm.py:1666`: `not self.app.host.is_iommu_supported()`), so `is_iommu_enabled(d)` is true for passthrough domains, and ordinary HVM qubes without passthrough are never granted `ioport_caps` or `iomem_caps`. Thus this path is only reachable on non-default configurations (e.g., manual `ioport_permission`/`iomem_permission` revocation or passthrough with IOMMU disabled).
  - What could not be established from source review alone: whether any Qubes fallback/debug configuration grants and revokes I/O port permissions on a non-IOMMU HVM domain.

- **Decisive observation for a lab test**:
  - On an Intel EPT host with an HVM domain created without IOMMU (`!is_iommu_enabled(d)`), permit an I/O port range (so `cache_flush_permitted(d)` becomes true), have the guest configure an MTRR range as UC and fault in EPT entries (so EPT entries hold `EMT = UC`, `ipat = 0`), then revoke the I/O port range via `ioports_deny_access()`. Observe that `p2m_memory_type_changed(d)` / `ept_memory_type_changed()` is never invoked and the domain's EPT entries remain `UC` with `ipat = 0` instead of being marked `EMT_INVALID` and re-resolved to `WB` with `ipat = 1`.

- **Duplicate search**:
  - Newest upstream `dev-qubes` (`/srv/qubes-lab/repos/xen` HEAD `119f9b8f47`): identical code in `xen/arch/x86/include/asm/iocap.h:38-48` (introduced in `c4e5cc2ccc` "x86/ept: limit calls to memory_type_changed()", 2022) and `xen/arch/x86/hvm/mtrr.c:789-793` (last touched by `d63b2c60f7` / `2d779cabdd`, May-June 2025, which kept `if ( cache_flush_permitted(d) && ... )`). Not fixed upstream.
  - `xsa-history.tsv`: `iocap.h` lists only `XSA-158` (`4a578b316eb9`, unrelated memop max order).
  - Tracker grep (`/srv/qubes-lab/tracker`): 0 matching leads or advisories (only an unrelated `variants/raw.tsv` hit for `X44-0036-01` and archived xen-devel mailing-list index lines).

- **Comparison with `r43`**:
  - Same bug exists in `r43`: `xen/arch/x86/include/asm/iocap.h:35-45` calls `memory_type_changed(d)` when `!is_iommu_enabled(d) && !cache_flush_permitted(d)`, while `r43` `xen/arch/x86/hvm/mtrr.c:779-787` checks `if ( (is_iommu_enabled(d) || cache_flush_permitted(d)) && d->vcpu && d->vcpu[0] )`, which is also unconditionally false whenever `ioports_deny_access()` or `iomem_deny_access()` calls it.

- **Variants checked**:
  - `xenidx.py similar r44:xen/arch/x86/include/asm/iocap.h:ioports_deny_access -k 15` and `xenidx.py query --tree r44 "memory_type_changed called after removing ioport or iomem access when cache_flush_permitted becomes false" -k 15`:
    - **Direct variant confirmed**: `xen/include/xen/iocap.h:35-49` (`iomem_deny_access()`) has the exact same contradictory call to `memory_type_changed(d)` when `!is_iommu_enabled(d) && !cache_flush_permitted(d)`.
    - Checked `ioports_permit_access()` (`asm/iocap.h:25-36`) and `iomem_permit_access()` (`xen/iocap.h:18-33`): safe — both call `memory_type_changed(d)` *after* `rangeset_add_range()`, when `cache_flush_permitted(d)` is now `true`.
    - Checked `hvm_set_mem_pinned_cacheattr()` (`hvm/mtrr.c:693`): calls `p2m_memory_type_changed(d)` directly (not `memory_type_changed(d)`), safe.

- **Optional features/modes/parameters**:
  - IOMMU (`is_iommu_enabled(d)`): enabled by default in Qubes OS for PCI passthrough domains (`qubes-core-admin/qubes/vm/qubesvm.py:1666` requires IOMMU for PCI devices unless explicitly overridden). Guest cannot disable IOMMU.
  - Intel EPT (`ept_memory_type_changed`): enabled by default on Intel VT-x hosts; AMD NPT does not implement `memory_type_changed` (`hostp2m->memory_type_changed == NULL`). Guest cannot change it.

- **Ratings**:
  - `defect: high` — unconditional logic contradiction (`!cache_flush_permitted(d)` in caller vs `cache_flush_permitted(d)` in callee) makes the EPT invalidation on capability revocation in both `ioports_deny_access()` and `iomem_deny_access()` dead code.
  - `trigger under Qubes defaults: low` — requires an Intel EPT HVM domain with `!is_iommu_enabled(d)` whose I/O port or IOMEM permissions are granted and later completely revoked while running; Qubes OS enforces IOMMU for passthrough domains and does not grant I/O caps to ordinary HVM qubes, and the impact is stale non-WB EPT cacheability on the domain's own RAM rather than memory corruption or host crash.
