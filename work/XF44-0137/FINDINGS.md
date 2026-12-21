# Findings — Chunk X44-0137 (`r44`)

## `scope.tsv` Reachability Check

`scope.tsv` classifies all three files in chunk X44-0137 (`xen/include/xen/domain_page.h`, `xen/include/xen/mm-frame.h`, and `xen/include/xen/mm.h`) as class `G` with the note:

> `memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured`

Checking that note against the code in `r44`:
1. Class `G` holds for all three headers, and their inline helpers are actually reached more broadly than `XENMEM_*` and MMU hypercalls alone: `__map_domain_page_global()` (`domain_page.h:49-52`) is also called from `EVTCHNOP_init_control` / `EVTCHNOP_expand_array` (`xen/common/event_fifo.c:437`), `VCPUOP_register_*` (`xen/common/domain.c:1887`), `DMOP` ioreq allocation (`xen/common/ioreq.c:294`), and HVM Viridian/guest-frame mapping (`xen/arch/x86/hvm/viridian/viridian.c:225`, `xen/arch/x86/hvm/hvm.c:2727`); `_mfn`/`mfn_x`/`_gfn`/`gfn_x` (`mm-frame.h:7,37`) are also called across grant-table, event-channel, IOMMU, and HVM emulation paths.
2. Within the note's statement `"PoD ... off unless configured"`, `gfn_max()` (`mm-frame.h:52-55`, sole caller `p2m_pod_demand_populate()` at `xen/arch/x86/mm/p2m-pod.c:1225`) and `put_page_alloc_ref()`'s caller `p2m_pod_set_cache_target()` (`p2m-pod.c:253`) can still be triggered by a compromised stubdomain on its target HVM domain even when the toolstack did not configure PoD at boot, because `XENMEM_populate_physmap` with `XENMEMF_populate_on_demand` passes `xsm_memory_adjust_reservation` (`XSM_TARGET`) and calls `guest_physmap_mark_populate_on_demand()` (`xen/common/memory.c:280-289`).
3. Two compiled functions in this chunk (`mfn_min` at `mm-frame.h:27-30` and `share_xen_page_with_privileged_guests` at `mm.h:636-640`) are boot-only or gated behind `XENPF_mem_hotadd` (`xsm_platform_op(XSM_PRIV)`), so those two individual functions are dom0/boot-only (`unreachable` by threat-model domains) within class-`G` headers.

---

## LEAD X44-0137-01 | xen/include/xen/mm.h:607 | accumulate_tlbflush() omits tlbflush_current_time() == 0 check and skips required TLB flushes

### Consequences
- `shown`: When `tlbflush_current_time()` returns `0` — which occurs both during every 32-bit `tlbflush_clock` wraparound (`0xffffffffU -> 0` in `pre_flush()`, before `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` runs `new_tlbflush_clock_period()`) and permanently whenever `tlb_clk_enabled == false` — `accumulate_tlbflush()` (`xen/include/xen/mm.h:606-613`) evaluates `page->tlbflush_timestamp <= tlbflush_current_time()` (`page->tlbflush_timestamp <= 0`) as `false` for every freed page with `page->u.free.need_tlbflush == true` and `page->tlbflush_timestamp >= 1`, leaving `*need_tlbflush == false` and skipping `filtered_flush_tlb_mask()` in `alloc_heap_pages()` / `alloc_color_heap_page()`.
- `shown`: Under `tlb_clk_enabled == false` (nested Xen on a hypervisor advertising assisted TLB flush, `xen/arch/x86/guest/hypervisor.c:45-46`), `page_set_tlbflush_timestamp()` (`xen/arch/x86/include/asm/flushtlb.h:36-37`) returns without writing `page->tlbflush_timestamp`, while `devalidate_page()` (`xen/arch/x86/mm.c:2709`) writes `page->nr_validated_ptes = 1U << PAGETABLE_ORDER` (`512`) into the same anonymous union (`xen/arch/x86/include/asm/mm.h:223-288`), leaving `page->tlbflush_timestamp == 512` on freed PV L1 (and unpreempted L2-L4) page-table pages so `512 <= 0` is `false` on reallocation.
- `inferred`: Skipping `filtered_flush_tlb_mask()` before handing a freed page back out of `alloc_heap_pages()` allows a PV64 domain (in Qubes, a compromised PV64 device-model stubdomain) that still holds a stale TLB entry for that MFN on another pCPU to read or write the page after it has been reallocated as another domain's RAM/page-table page or as a Xen heap (`alloc_xenheap_pages()`) page (cross-domain memory read/write or Xen heap memory corruption).

### Path from the Attacker to the Line
1. **Clock-advance and stale-TLB setup from a PV64 stubdomain:**
   - `HYPERVISOR_mmu_update` -> `do_mmu_update()` (`xen/arch/x86/mm.c:3989`) -> `mod_l1_entry()` (`xen/arch/x86/mm.c:2152,2249-2255`) clears a guest L1 PTE in memory without flushing the pCPU's TLB.
   - `HYPERVISOR_memory_op(XENMEM_decrease_reservation, ...)` -> `do_memory_op()` (`xen/common/memory.c:1395`) -> `decrease_reservation()` (`xen/common/memory.c:566`) -> `guest_remove_page()` (`xen/common/memory.c:429,552`) -> `put_page()` -> `free_domheap_pages()` (`xen/common/page_alloc.c:2741,2818`) -> `free_heap_pages()` (`xen/common/page_alloc.c:1540,1555`) -> `mark_page_free()` (`xen/common/page_alloc.c:1526-1528`), which sets `pg->u.free.need_tlbflush = true` and stamps `pg->tlbflush_timestamp = tlbflush_current_time()` (e.g. `0xffffffffU`).
   - `HYPERVISOR_mmuext_op(MMUEXT_TLB_FLUSH_LOCAL)` -> `do_mmuext_op()` (`xen/arch/x86/mm.c:3756-3758`) -> `flush_tlb_local()` -> `flush_area_local()` (`xen/arch/x86/flushtlb.c:224`) -> `do_tlb_flush()` (`xen/arch/x86/flushtlb.c:89`) -> `pre_flush()` (`xen/arch/x86/flushtlb.c:41-61`), which increments `tlbflush_clock` via `cmpxchg` until it wraps `0xffffffffU -> 0` and raises `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` (`xen/arch/x86/flushtlb.c:56-57`).
2. **Page reallocation hitting the defective check before the wraparound softirq completes (or at any time when `!tlb_clk_enabled`):**
   - Any guest or dom0 allocation hypercall (e.g. `HYPERVISOR_memory_op(XENMEM_increase_reservation)` / `XENMEM_populate_physmap` at `xen/common/memory.c:1395` -> `alloc_domheap_pages()` at `xen/common/page_alloc.c:2674`, or any hypercall invoking `alloc_xenheap_pages()` / `_xmalloc()` -> `xen/common/page_alloc.c:2521`) -> `alloc_heap_pages()` (`xen/common/page_alloc.c:973,1103`) -> `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`, specifically line `607`).

### What the Attacker Controls and What Goes Wrong
- **Attacker-controlled inputs:** A PV64 stubdomain controls when it maps, unmaps (without local `INVLPG`), and frees its own pages (`XENMEM_decrease_reservation`), can advance `tlbflush_clock` by issuing local TLB-flush hypercalls (`MMUEXT_TLB_FLUSH_LOCAL` or CR3 switches), and can trigger domheap and xenheap allocations via hypercalls (`XENMEM_increase_reservation`, grant/event/xmalloc allocations).
- **Quoted code and defect:**
  In `xen/arch/x86/include/asm/flushtlb.h:27-31` and `56-71`, Xen's TLB clock contract explicitly defines `tlbflush_current_time() == 0` as a forced-flush state:
  ```c
  static inline uint32_t tlbflush_current_time(void)
  {
      /* Returning 0 from tlbflush_current_time will always force a flush. */
      return tlb_clk_enabled ? tlbflush_clock : 0;
  }
  ...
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
  When `tlbflush_clock` wraps from `0xffffffffU` to `0` in `pre_flush()` (`xen/arch/x86/flushtlb.c:51-57`), only the wrapping pCPU flushes its own TLB immediately; the global TLB shootdown of all other pCPUs (`new_tlbflush_clock_period()`, `xen/arch/x86/smp.c:297-309`) is deferred to `NEW_TLBFLUSH_CLOCK_PERIOD_SOFTIRQ` (which cannot run until the current hypercall/interrupt exits to softirq context and finishes acquiring `flush_lock` and waiting on IPIs).

  However, `accumulate_tlbflush()` (`xen/include/xen/mm.h:602-614`) omits the `curr_time == 0` check:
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
  1. **Wraparound omission (`tlbflush_clock == 0`):** While `tlbflush_clock == 0` (before `new_tlbflush_clock_period()` flushes remote pCPUs and increments `tlbflush_clock` to `1`), `tlbflush_current_time()` returns `0`. For every freed page stamped prior to the wrap (`page->tlbflush_timestamp >= 1`), `page->tlbflush_timestamp <= 0` is `false`. `accumulate_tlbflush()` leaves `*need_tlbflush` unchanged (`false`), `init_free_page_fields()` (`xen/common/page_alloc.c:1106`) clears `u.inuse.type_info = 0`, and `alloc_heap_pages()` (`xen/common/page_alloc.c:1146-1147`) skips `filtered_flush_tlb_mask()` completely.
  2. **Multi-page (`order > 0`) timestamp overwrite across `0 -> 1`:** If one page in a multi-page allocation was freed while `tlbflush_clock == 0` (`page->tlbflush_timestamp == 0`), it sets `*need_tlbflush = true` and `*tlbflush_timestamp = 0`; if `new_tlbflush_clock_period()` runs concurrently and advances `tlbflush_clock` to `1..k` while a later page in the same `order > 0` loop has timestamp `1 <= ts <= curr_time`, line 609 (`page->tlbflush_timestamp > *tlbflush_timestamp`) replaces `0` with `ts`, or if `ts` was pre-wrap (`> curr_time`) while `curr_time == 0`, the pre-wrap page is ignored.
  3. **Nested Xen (`tlb_clk_enabled == false`):** When Xen runs nested on Xen or Hyper-V with assisted TLB flush (`xen/arch/x86/guest/hypervisor.c:45-46`), `tlb_clk_enabled` is `false`, `tlbflush_current_time()` always returns `0`, and `page_set_tlbflush_timestamp()` (`xen/arch/x86/include/asm/flushtlb.h:36-37`) returns early without modifying `page->tlbflush_timestamp`. Because `tlbflush_timestamp` shares a union with `nr_validated_ptes` (`xen/arch/x86/include/asm/mm.h:229,283`), freeing any PV page table demoted via `devalidate_page()` (`xen/arch/x86/mm.c:2709`, which sets `page->nr_validated_ptes = 512`) leaves `page->tlbflush_timestamp == 512`, causing `512 <= 0` to evaluate `false` and skip `filtered_flush_tlb_mask()` (even though `arch_flush_tlb_mask` uses `FLUSH_NO_ASSIST`).

### Preconditions under Qubes Defaults
- **Domain type:** Only a PV domain can install direct MFN mappings into hardware CR3 page tables and retain stale host TLB entries after freeing a page. Under Qubes OS 4.3 and 4.4 defaults (`CONFIG_PV=y`, `# CONFIG_PV32 is not set`), every HVM qube (including `sys-net`, `sys-usb`, and HVM AppVMs/StandaloneVMs) runs a 64-bit PV Linux device-model stubdomain (`LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2082`, `linux-stubdom` enabled by default in `qubes-core-admin/templates/libvirt/xen.xml:196`). PVH AppVMs and HVM qubes themselves use HAP (EPT/NPT), where `guest_physmap_remove_page()` flushes EPT/NPT synchronously via `p2m_tlb_flush_sync()`.
- **Host CPU count & XSM:** At least 2 online pCPUs (standard on Qubes hardware; `smt=off` leaves physical cores online). `# CONFIG_XSM is not set` (`dummy.h` permits `XENMEM_decrease_reservation`, `XENMEM_increase_reservation`, `MMUEXT_TLB_FLUSH_LOCAL`, and `mmu_update` by any PV stubdomain on itself).
- **What could not be established from source review alone:** Exact wall-clock time required for a 1-vCPU PV64 stubdomain to drive `tlbflush_clock` through `2^32` ticks on bare-metal hardware, and the empirical hit rate of the window between `cmpxchg(&tlbflush_clock, 0xffffffffU, 0)` on one pCPU and `new_tlbflush_clock_period()` executing its softirq IPI shootdown before `alloc_heap_pages()` returns on another pCPU.

### Decisive Observation for a Lab Test
In a lab Xen build (or live hypervisor probe/kprobe or debug counter on bare-metal or nested KVM), set or advance `tlbflush_clock` near `0xffffffffU`, have one pCPU hold a freed PV page with `need_tlbflush == true` and `tlbflush_timestamp == 0xffffffffU` while `pre_flush()` wraps `tlbflush_clock` to `0` before `new_tlbflush_clock_period()` runs (or boot Xen nested with `tlb_clk_enabled == false` and free an L1 PV page table so `tlbflush_timestamp == 512`), allocate that MFN on a second pCPU via `alloc_domheap_pages()` / `alloc_xenheap_pages()`, and observe that `accumulate_tlbflush()` leaves `need_tlbflush == false`, `perfc(need_flush_tlb_flush)` / `filtered_flush_tlb_mask()` is not invoked, and the first pCPU's stale TLB entry still translates to the reallocated MFN.

### Duplicate Search
- **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable):** `git log -L 591,603:xen/include/xen/mm.h` and `git blame` show `accumulate_tlbflush()` is unchanged since commit `80943aa40e30` (`2016-09-20`, extracted verbatim from `a902c12ee45f`, `2012-10-15`). Not fixed upstream. Even with XSA-511 (`ed7e656e6c18`) applied in `4.23-unstable`, `alloc_heap_pages()`, `scrub_free_pages()`, `alloc_color_heap_page()`, and `prepare_staticmem_pages()` all call the unfixed `accumulate_tlbflush()`.
- **`xsa-history.tsv`:** Checked `XSA-222`, `XSA-311`, `XSA-346`, `XSA-511` on `xen/include/xen/mm.h` and all XSAs on `xen/common/page_alloc.c`; none addresses `tlbflush_current_time() == 0` in `accumulate_tlbflush()`.
- **Tracker grep (`ssh aws` `/srv/qubes-lab/tracker`):** Grepped for `accumulate_tlbflush`, `tlbflush_clock`, `tlbflush_current_time`, and `new_tlbflush_clock_period`; zero existing advisories, issues, or leads cover this defect.

### Comparison with `r43`
`r43` (`xen/include/xen/mm.h:591-603`) has the exact same `accumulate_tlbflush()` implementation line for line (`page->tlbflush_timestamp <= tlbflush_current_time()`), and `r43` `xen/arch/x86/flushtlb.c`, `xen/arch/x86/include/asm/flushtlb.h`, and `xen/arch/x86/mm.c:devalidate_page` have the identical `tlbflush_clock` wraparound and `nr_validated_ptes` union layout. Both `r44` and `r43` are affected.

### Variants Checked
Ran `xenidx.py similar r44:xen/include/xen/mm.h:accumulate_tlbflush -k 15` and `xenidx.py query --tree r44 "compare page tlbflush_timestamp against tlbflush_current_time to skip TLB flush" -k 15`, plus `grep -rn 'tlbflush_current_time\|tlbflush_timestamp\|tlbflush_filter'`:
- `xen/arch/x86/include/asm/flushtlb.h:56-71` (`NEED_FLUSH`) and `77-88` (`tlbflush_filter`): clean — `NEED_FLUSH()` explicitly checks `(curr_time == 0) || ...`, and `tlbflush_filter()` also short-circuits `if ( !tlb_clk_enabled ) return;` leaving all CPUs set in `mask`.
- `xen/arch/x86/domain_page.c:106,153` (`map_domain_page` mapcache epoch wrap): clean — line 153 stamps `dcache->tlbflush_timestamp = tlbflush_current_time()`, and line 106 tests `NEED_FLUSH(this_cpu(tlbflush_time), dcache->tlbflush_timestamp)`, which forces a flush when `curr_time == 0`.
- `xen/arch/x86/mm.c:3053` (`_get_page_type` type-change flush) and `xen/arch/x86/mm/shadow/common.c:586` (`shadow_alloc`): clean — both pass `page->tlbflush_timestamp` directly to `tlbflush_filter(mask, ...)` without gating on `accumulate_tlbflush()`, so `tlbflush_filter()` / `NEED_FLUSH()` properly flushes when `!tlb_clk_enabled` or `curr_time == 0`.
- `xen/arch/arm/include/asm/flushtlb.h:13`, `xen/arch/ppc/include/asm/flushtlb.h:14`, `xen/arch/riscv/include/asm/flushtlb.h:44` (not built on Qubes x86_64): define `#define tlbflush_current_time() (0)` and write `0` in `page_set_tlbflush_timestamp()`, where `0 <= 0` holds because `tlbflush_timestamp` is not unioned with x86 PV `nr_validated_ptes`.

### Optional Features, Modes and Parameters
- **64-bit PV guest support (`CONFIG_PV`):** Enabled (`CONFIG_PV=y` in `xen/.config`). Used by Qubes Linux stubdomains (`linux-stubdom` default `True` in `qubes-core-admin/templates/libvirt/xen.xml:196`, `LIBXL_DOMAIN_TYPE_PV` in `tools/libs/light/libxl_dm.c:2082`). Cannot be changed by a guest.
- **PV DomU XPTI and PCID (`xpti`, `pcid` Xen command-line parameters):** Not overridden in `qubes-vmm-xen/xen.spec.in:779-784`, so Xen defaults apply: `opt_xpti_domu = 0` on AMD and `RDCL_NO` Intel CPUs (`xen/arch/x86/spec_ctrl.c:386-392`), and `opt_xpti_domu = 1` with `opt_pcid = PCID_XPTI` (`X86_CR3_NOFLUSH`, preserving guest TLB entries across hypercalls) on older Intel CPUs (`xen/arch/x86/pv/domain.c:60,448-499`). Cannot be changed by a guest.
- **TLB clock (`tlb_clk_enabled`):** `true` by default on bare-metal Qubes (`xen/arch/x86/flushtlb.c:31`); set to `false` only when Xen itself boots as a nested guest on a hypervisor providing assisted TLB flush (`xen/arch/x86/guest/hypervisor.c:45-46`). Cannot be changed by a guest.

### Ratings
- `defect: high` — `accumulate_tlbflush()` directly violates `flushtlb.h`'s `tlbflush_current_time() == 0` forced-flush invariant (`flushtlb.h:29-30,61-68`), skipping `filtered_flush_tlb_mask()` during `tlbflush_clock == 0` wraparound windows on bare metal and permanently for freed PV page-table pages when `tlb_clk_enabled == false`.
- `trigger under Qubes defaults: low` — Reachable on stock bare-metal Qubes OS defaults from any compromised PV64 device-model stubdomain without non-default options, but requires driving ~`2^32` `tlbflush_clock` ticks per wraparound and hitting the asynchronous softirq window before `new_tlbflush_clock_period()` completes on the wrapping pCPU.

---

## LEAD X44-0137-02 | xen/include/xen/mm.h:606 | MEMF_no_tlbflush deferred accumulation reads page->u.free.need_tlbflush after init_free_page_fields() zeroes it

### Consequences
- `shown`: During creation of any new domain (`!d->creation_finished`), `populate_physmap()` (`xen/common/memory.c:246-256`) sets `MEMF_no_tlbflush` (`xen/include/xen/mm.h:226`), causing `alloc_heap_pages()` (`xen/common/page_alloc.c:1102-1106`) to skip `accumulate_tlbflush()` and immediately call `init_free_page_fields(&pg[i])` (`xen/common/page_alloc.c:966-970`), which writes `pg->u.inuse.type_info = 0` — overwriting the overlapping `union u` field `pg->u.free.need_tlbflush` to `false` (`xen/arch/x86/include/asm/mm.h:159-199`). When `populate_physmap()` then calls `accumulate_tlbflush(&need_tlbflush, &page[j], &tlbflush_timestamp)` (`xen/common/memory.c:402` -> `xen/include/xen/mm.h:606`), `page->u.free.need_tlbflush` is unconditionally `false`, so `populate_physmap()`'s `if ( need_tlbflush ) filtered_flush_tlb_mask(tlbflush_timestamp);` (`xen/common/memory.c:420-421`) is dead code and never executes.
- `shown`: Under Qubes OS defaults (`opt_scrub_domheap == false` at `xen/common/page_alloc.c:249`, `# CONFIG_XSM is not set`, and XSA-511 `ed7e656e6c18` absent from both `r44` and `r43`), when a live PV64 stubdomain (`!d->is_dying`) frees a page via `XENMEM_decrease_reservation`, `free_domheap_pages()` (`xen/common/page_alloc.c:2801-2802,2818`) passes `scrub = false` to `free_heap_pages()`, so `PGC_need_scrub` is never set and neither idle scrubbing nor allocation scrubbing touches the page. No TLB shootdown is ever sent to the PV64 stubdomain's pCPU before, during, or after `populate_physmap()` assigns the page to a newly created qube and `domain_unpause_by_systemcontroller()` (`xen/common/domain.c:1695-1739`) unpauses it.
- `inferred`: A compromised 1-vCPU PV64 stubdomain (e.g. `sys-net-dm` or `sys-usb-dm`) running on one pCPU can retain a live read/write hardware TLB entry to physical pages it freed and thereby read and modify the memory (kernel image, initramfs, page tables, or runtime RAM) of any newly launched qube (dispVM, PVH AppVM, HVM qube, or another stubdomain) built concurrently by dom0 on another pCPU.

### Path from the Attacker to the Line
1. **Attacker (compromised PV64 stubdomain on pCPU A) caches a writable TLB entry and frees the page without flushing pCPU A's TLB:**
   - Accesses virtual address `VA` mapped RW by guest L1 PTE -> hardware TLB on pCPU A caches `VA -> MFN M (RW)`.
   - `HYPERVISOR_mmu_update` -> `do_mmu_update()` (`xen/arch/x86/mm.c:3989`) -> `mod_l1_entry()` (`xen/arch/x86/mm.c:2152,2249-2255`) zeroes the L1 PTE in RAM and drops the type/page reference without flushing pCPU A's TLB (and hypercall entry/exit preserves pCPU A's guest TLB because `opt_xpti_domu == 0` on AMD and `RDCL_NO` Intel CPUs, and uses `X86_CR3_NOFLUSH` with `PCID_XPTI` on older Intel CPUs).
   - `HYPERVISOR_memory_op(XENMEM_decrease_reservation, M)` -> `do_memory_op()` (`xen/common/memory.c:1395`) -> `decrease_reservation()` (`xen/common/memory.c:566`) -> `guest_remove_page()` (`xen/common/memory.c:429,550,552`) -> `free_domheap_pages()` (`xen/common/page_alloc.c:2741,2801-2802,2818`, `scrub = false`) -> `free_heap_pages()` (`xen/common/page_alloc.c:1540,1555`) -> `mark_page_free()` (`xen/common/page_alloc.c:1526-1528`), setting `pg->u.free.need_tlbflush = true` and `pg->tlbflush_timestamp = tlbflush_current_time()` without sending any TLB flush.
2. **New qube creation on pCPU B reallocates `MFN M` without flushing pCPU A's TLB:**
   - Dom0 toolstack (`libxl`) creates any new qube and invokes `HYPERVISOR_memory_op(XENMEM_populate_physmap, ...)` while `!d->creation_finished` -> `do_memory_op()` (`xen/common/memory.c:1395`) -> `populate_physmap()` (`xen/common/memory.c:229,246-256`), which sets `a->memflags |= MEMF_no_tlbflush` (`xen/include/xen/mm.h:226`).
   - `populate_physmap()` (`xen/common/memory.c:358`) -> `alloc_domheap_pages()` (`xen/common/page_alloc.c:2674,2702/2706`) -> `alloc_heap_pages()` (`xen/common/page_alloc.c:973,1102-1106`): skips `accumulate_tlbflush()` because `memflags & MEMF_no_tlbflush` is set, and calls `init_free_page_fields(&pg[i])` (`xen/common/page_alloc.c:966-970`), which sets `pg->u.inuse.type_info = 0`, zeroing `pg->u.free.need_tlbflush`.
   - `populate_physmap()` (`xen/common/memory.c:399-404`) -> `accumulate_tlbflush(&need_tlbflush, &page[j], &tlbflush_timestamp)` (`xen/include/xen/mm.h:602-606`), where `page->u.free.need_tlbflush` is `false`, so `filtered_flush_tlb_mask()` at `xen/common/memory.c:420-421` is not called.

### What the Attacker Controls and What Goes Wrong
- **Attacker-controlled inputs:** The PV64 stubdomain controls which of its own MFNs it caches in its pCPU's TLB in RW mode, unmaps via `mmu_update` without `INVLPG`, and releases back to the domheap buddy allocator via `XENMEM_decrease_reservation` (LIFO per-node/zone buddy head reuse), while remaining busy in guest ring 3/ring 1 on its pCPU as dom0 starts a new qube (e.g. a periodic/on-demand dispVM or AppVM).
- **Quoted code and defect:**
  1. `xen/include/xen/mm.h:225-226` and `602-614`:
     ```c
     #define _MEMF_no_tlbflush 6
     #define  MEMF_no_tlbflush (1U<<_MEMF_no_tlbflush)
     ...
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
  2. `xen/arch/x86/include/asm/mm.h:159-199` (`u.inuse.type_info` aliases `u.free.need_tlbflush` inside `union u`):
     ```c
         union {
             /* Page is in use: ((count_info & PGC_count_mask) != 0). */
             struct {
                 unsigned long type_info;
             } inuse;
             ...
             /* Page is on a free list: ((count_info & PGC_count_mask) == 0). */
             union {
                 struct {
                     unsigned int first_dirty;
                     bool need_tlbflush;
                     uint8_t  scrub_state;
                 };
                 unsigned long val;
             } free;
         } u;
     ```
  3. `xen/common/page_alloc.c:966-970` and `1100-1107`:
     ```c
     static void init_free_page_fields(struct page_info *pg)
     {
         pg->u.inuse.type_info = PGT_TYPE_INFO_INITIALIZER; /* 0 on x86_64 */
         page_set_owner(pg, NULL);
     }
     ...
             pg[i].count_info = PGC_state_inuse | (pg[i].count_info & PGC_need_scrub);

             if ( !(memflags & MEMF_no_tlbflush) )
                 accumulate_tlbflush(&need_tlbflush, &pg[i],
                                     &tlbflush_timestamp);

             init_free_page_fields(&pg[i]);
     ```
  4. `xen/common/memory.c:246-256, 399-404, 420-421`:
     ```c
         if ( unlikely(!d->creation_finished) )
         {
             a->memflags |= MEMF_no_tlbflush;
             a->memflags |= MEMF_no_icache_flush;
         }
     ...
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
  Because `init_free_page_fields(&pg[i])` sets `pg[i].u.inuse.type_info = 0` inside `alloc_heap_pages()` (and `alloc_color_heap_page()` at `page_alloc.c:2101`), `page[j].u.free.need_tlbflush` is **always `0`** by the time `alloc_domheap_pages()` returns `page` to `populate_physmap()`. Consequently, `accumulate_tlbflush()` at `xen/common/memory.c:402` never sets `need_tlbflush = true`, and `filtered_flush_tlb_mask()` at `xen/common/memory.c:421` is never called. Neither `guest_physmap_add_page()` nor `domain_unpause_by_systemcontroller()` (`xen/common/domain.c:1695-1739`) flushes remote host PV TLBs.

### Preconditions under Qubes Defaults
- **Domain type & privilege:** Compromised PV64 device-model stubdomain (`sys-net-dm`, `sys-usb-dm`, or any HVM qube's stubdom; 1 vCPU, `LIBXL_DOMAIN_TYPE_PV`) executing on one pCPU while dom0 builds any new qube (`!d->creation_finished`) on another pCPU.
- **Configuration & XSM:** Stock Qubes OS 4.3 (`r43`) or 4.4 (`r44`) build (`CONFIG_PV=y`, `# CONFIG_XSM is not set`, `opt_scrub_domheap == false` by default, XSA-511 not applied). No non-default boot parameter (`xsm=silo` or `scrub-domheap`) is required: unlike the narrow scrub-order window described in XSA-511's advisory text, here the TLB flush is omitted altogether and `free_domheap_pages()` does not scrub pages freed by a live domain (`scrub = false` at `xen/common/page_alloc.c:2801-2802`).
- **What could not be established from source review alone:** How long a stale non-global TLB entry survives on pCPU A under realistic dom0/stubdom scheduling pressure while dom0 populates and boots a new qube on pCPU B (though a busy stubdom vCPU gets full scheduler timeslices of tens of milliseconds without context switch on an otherwise lightly loaded multi-core host, and with `PCID_XPTI` / `PCID_ALL` entries can even survive hypervisor transitions).

### Decisive Observation for a Lab Test
On a Qubes `r43` or `r44` Xen host with >= 2 pCPUs:
1. Pin a PV64 test/stub domain vCPU to pCPU 1; have it write a marker to a mapped RW RAM page `M` (warming pCPU 1's TLB for `VA -> M`), zero `VA`'s L1 PTE via `HYPERVISOR_mmu_update` without `INVLPG`, free `M` via `XENMEM_decrease_reservation`, and spin in ring 3/ring 1 periodically reading/writing `VA` without faulting.
2. From dom0 on pCPU 0, create a new PVH or HVM domain (`xl create` / `qvm-start`, which calls `XENMEM_populate_physmap` while `!d->creation_finished`).
3. Observe both (a) `xl debug-keys` / `perfc` or hypervisor trace confirming `populate_physmap()` never increments `need_flush_tlb_flush` (`filtered_flush_tlb_mask` never runs during `populate_physmap`), and (b) once `M` is allocated to the new domain, reads/writes to `VA` inside the PV64 domain on pCPU 1 directly observe or modify the new domain's memory contents without triggering a page fault.

### Duplicate Search
- **Newest upstream tree (`ssh aws` `/srv/qubes-lab/repos/xen`, HEAD `119f9b8f47`, 4.23-unstable):** Upstream commit `ed7e656e6c18` (`2026-08-04`, XSA-511 / CVE-2026-79603, `"xen/page_alloc: ensure TLB flush is done ahead of page scrubbing"`) removed `MEMF_no_tlbflush` from `xen/include/xen/mm.h` and `populate_physmap()` in `xen/common/memory.c`, running `accumulate_tlbflush()` unconditionally before `init_free_page_fields()` inside `alloc_heap_pages()`. Thus `4.23-unstable` no longer has `X44-0137-02`.
- **Qubes `r44` and `r43` trees & tracker grep (`ssh aws` `/srv/qubes-lab/tracker`):** Neither `r44` (`qubes-vmm-xen` `main` 4.22.0-1) nor `r43` (`qubes-vmm-xen` `release4.3` 4.19.6-9) carries `ed7e656e6c18` / `6dd278418c` (XSA-511). Tracker search (`work/EXP-U24-ver/SUMMARY.md:19` and `work/EXP-U68/covered-clean.md:37,87`) shows XSA-511 was previously triaged as **not applicable** to Qubes based on XSA-511's advisory statement that impact only affected `xsm=silo scrub-domheap` deployments (scrubbing ahead of TLB flush). No tracker entry, issue, or advisory recognized that `init_free_page_fields()` zeroes `u.free.need_tlbflush` before `populate_physmap()` calls `accumulate_tlbflush()`, completely suppressing the TLB flush during domain creation on default Qubes systems without `xsm=silo` or `scrub-domheap`.

### Comparison with `r43`
`r43` has the exact same defect:
- `r43` `xen/include/xen/mm.h:203-204` defines `_MEMF_no_tlbflush` / `MEMF_no_tlbflush`, and lines `591-603` define `accumulate_tlbflush()` checking `page->u.free.need_tlbflush`.
- `r43` `xen/common/page_alloc.c:1041-1045` skips `accumulate_tlbflush()` when `memflags & MEMF_no_tlbflush` and calls `init_free_page_fields(&pg[i])`, setting `pg->u.inuse.type_info = 0` (`u.free.need_tlbflush = false`).
- `r43` `xen/common/memory.c:175-185, 285-290, 306-307` sets `a->memflags |= MEMF_no_tlbflush` when `!d->creation_finished` and calls `accumulate_tlbflush(&need_tlbflush, &page[j], &tlbflush_timestamp)` after `alloc_domheap_pages()` has already zeroed `u.free.need_tlbflush`.

### Variants Checked
Ran `xenidx.py similar r44:xen/include/xen/mm.h:accumulate_tlbflush -k 15`, `xenidx.py query --tree r44 "defer TLB flush after allocating pages and clearing page_info union fields" -k 15`, and inspected all callers of `accumulate_tlbflush()` and `init_free_page_fields()` (`grep -rn 'accumulate_tlbflush\|init_free_page_fields\|u\.free\.'`):
- `xen/common/page_alloc.c:1103-1106` (`alloc_heap_pages` when `!(memflags & MEMF_no_tlbflush)`): calls `accumulate_tlbflush()` on line 1103 **before** `init_free_page_fields(&pg[i])` on line 1106 (`u.free.need_tlbflush` is still intact there; note though that lines 1118-1127 scrub the page *before* line 1147 calls `filtered_flush_tlb_mask()`, which is the separate scrub-before-flush ordering fixed by XSA-511 when `PGC_need_scrub` is set).
- `xen/common/page_alloc.c:2098-2101` (`alloc_color_heap_page`, `# CONFIG_LLC_COLORING is not set`): likewise calls `accumulate_tlbflush()` before `init_free_page_fields(pg)` when `!(memflags & MEMF_no_tlbflush)`, and skips it when `MEMF_no_tlbflush` is set.
- `xen/common/page_alloc.c:3030-3039` (`prepare_staticmem_pages`, static memory): calls `accumulate_tlbflush()` on line 3031 before `init_free_page_fields(&pg[i])` on line 3039, and `acquire_reserved_page()` does not pass `MEMF_no_tlbflush` unless `populate_physmap()` passed `a->memflags` (staticmem is not enabled on x86 Qubes).
- Checked all other reads of `u.free.{first_dirty,need_tlbflush,scrub_state,val}` in `xen/common/page_alloc.c`: all other reads occur while the page is still `PGC_state_free` under `heap_lock` prior to `init_free_page_fields()`.

### Optional Features, Modes and Parameters
- **XSA-511 backport (`ed7e656e6c18` / `xsa511.patch` / `xsa511-4.19.patch`):** Absent in both Qubes `r44` (`qubes-vmm-xen` `main` `9b0525df4bcc`, 4.22.0-1) and `r43` (`qubes-vmm-xen` `release4.3` `60777e871b5a`, 4.19.6-9). Cannot be changed by a guest.
- **64-bit PV stubdomains (`CONFIG_PV=y`, `linux-stubdom`):** Enabled by default in Qubes (`xen/.config`, `qubes-core-admin/templates/libvirt/xen.xml:196`, `tools/libs/light/libxl_dm.c:2082`). Cannot be changed by a guest.
- **Domheap free-time scrubbing (`scrub-domheap` Xen command-line option):** Disabled by default (`static bool __read_mostly opt_scrub_domheap;` = `false` at `xen/common/page_alloc.c:249`, not set in `qubes-vmm-xen/xen.spec.in:779-784`). Even if `scrub-domheap=1` were enabled by an administrator, `populate_physmap()` still omits `filtered_flush_tlb_mask()` completely in `r44` and `r43`, so a stale writable PV TLB entry still survives both scrubbing and reassignment to the new domain. Cannot be changed by a guest.
- **PV DomU XPTI and PCID (`xpti`, `pcid`):** Default `opt_xpti_domu = 0` on AMD and `RDCL_NO` Intel CPUs (`xen/arch/x86/spec_ctrl.c:386-392`), and `opt_xpti_domu = 1` with `PCID_XPTI` (`X86_CR3_NOFLUSH`) on older Intel CPUs (`xen/arch/x86/pv/domain.c:60,448-499`). Cannot be changed by a guest.

### Ratings
- `defect: high` — `populate_physmap()`'s `MEMF_no_tlbflush` deferred `accumulate_tlbflush()` path (`xen/common/memory.c:256,399-404,420-421` -> `xen/include/xen/mm.h:606`) reads `page->u.free.need_tlbflush` after `init_free_page_fields()` has unconditionally zeroed the overlapping `u.inuse.type_info` union member, making the deferred TLB shootdown dead code on every new domain's `populate_physmap()` allocation in both `r44` and `r43`.
- `trigger under Qubes defaults: high` — Every HVM qube on stock Qubes OS (`sys-net`, `sys-usb`, HVM AppVMs) runs a PV64 stubdomain capable of freeing pages while keeping a live RW TLB entry on its pCPU (`mod_l1_entry` + `XENMEM_decrease_reservation`), and every new qube startup runs `populate_physmap()` with `!d->creation_finished` (`MEMF_no_tlbflush`), requiring no non-default hypervisor or VM options.
