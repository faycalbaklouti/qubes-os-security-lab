# Bug-Class Audit Checklist: X44-0157 (`xen/drivers/passthrough/amd/iommu_map.c:1-906`, r44)

## Scope and `scope.tsv` Reachability Check

`scope.tsv` assigns `xen/drivers/passthrough/amd/iommu_map.c` to class `G` with the note: "PCI passthrough to sys-net/sys-usb: IOMMU mappings and fault handling for device DMA, pirq and MSI binding from the stub domain, EOI and MSI-X table writes from the qube, interrupts from the device."

Verification against `r44`:
- Class `G` is accurate, and `amd_iommu_map_page`, `amd_iommu_unmap_page`, `amd_iommu_flush_iotlb_pages`, `amd_iommu_print_entries` (when `iommu_verbose` is set), and their static helpers (`pfn_to_pde_idx`, `clear_iommu_pte_present`, `set_iommu_pde_present`, `set_iommu_pte_present`, `set_iommu_ptes_present`, `iommu_pde_from_dfn`, `queue_free_pt`, `flush_count`) are reached by HVM driver domains (`sys-net`, `sys-usb`, where `clear_iommu_hap_pt_share()` in `iommu_init.c:1474` forces `need_iommu_pt_sync(d) == true`) and their PV64 stub domains (`sys-net-dm`, `sys-usb-dm`).
- Inaccuracy 1: `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:694-768`) is reachable by **any** unprivileged PVH, HVM, or PV guest (without PCI passthrough) via `XENMEM_reserved_device_memory_map` (`xen/common/memory.c:1995-2020`, no XSM check).
- Inaccuracy 2: `iommu_map.c` contains no runtime pirq/MSI binding, EOI, or MSI-X table write handling (`amd_iommu_set_intremap_table` at lines 224-244 is only called from `__init` boot setup and dom0 `PHYSDEVOP_pci_device_add`).

## Per-Class Audit

### (a) Sizes, counts, and indices from a guest: overflow, truncation, signedness, off-by-one, missing upper bound
- Checked `pfn_to_pde_idx()` (`iommu_map.c:28-35`): shift `PTE_PER_TABLE_SHIFT * (--level)` is `9 * (level - 1)`; callers bound `1 <= level <= 6` (`iommu_pde_from_dfn:280`, `amd_iommu_print_entries:566-589`, where `paging_mode` is 3-bit `0..7` and `9 * 6 = 54 < 64`), and output is masked by `& ~PTE_PER_TABLE_MASK` (`0x1ff`).
- Checked `set_iommu_ptes_present()` (`iommu_map.c:113-155`): `page_sz = 1UL << (9 * (pde_level - 1))`; sole caller `iommu_pde_from_dfn:324` passes `pde_level = next_level` (`1..5`), `nr_ptes = PTE_PER_TABLE_SIZE` (512), and `pfn` aligned so `pfn_to_pde_idx(pfn, next_level) == 0`; explicit upper-bound guard at line 126.
- Checked `iommu_pde_from_dfn()` (`iommu_map.c:267-377`): checks `!table || target < 1 || level < target || level > 6` at line 280; checks `dfn >> (9 * level)` at line 290 (shift `<= 54`); checks `pfn = dfn & ~((1UL << (9 * next_level)) - 1)` at line 310 (`next_level <= 5`, shift `<= 45`). Checked line 306 `&& next_table_mfn`: would fail to shatter a superpage mapped at MFN 0, which untrusted guests cannot allocate or superpage-map.
- Checked `amd_iommu_map_page()` (`iommu_map.c:399-483`): `level = (IOMMUF_order(flags) / 9) + 1`; coalescing loop at line 452 (`++level < hd->arch.amd.paging_mode`) omits checking `hd->platform_ops->page_sizes`.
- Checked `amd_iommu_unmap_page()` (`iommu_map.c:485-550`): `level = (order / 9) + 1` at line 490 does not mask `order` with `IOMMUF_order()` even though `iommu_unmap()` (`xen/drivers/passthrough/iommu.c:425`) passes `flags | IOMMUF_order(order)` (currently no caller passes `IOMMUF_preempt` to `iommu_unmap()`).
- Checked `flush_count()` (`iommu_map.c:596-604`) and `amd_iommu_flush_iotlb_pages()` (`iommu_map.c:606-647`): line 623 checks `dfn_l + page_count < dfn_l` before calling `flush_count()`; `iommu_iotlb_flush()` (`iommu.c:485`) returns early if `!page_count`, preventing underflow in `dfn + page_count - 1`.
- Checked `amd_iommu_reserve_domain_unity_map()` / `_unmap()` (`iommu_map.c:649-692`): `map->addr + map->length - 1` comes from ACPI IVMD entries validated in `iommu_acpi.c`.
- Checked `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:694-768`): `bdf` iterates `0..ivrs_bdf_entries-1` (up to 65,536); `req = ivrs_mappings[bdf].dte_requestor_id` is bounded in `iommu_acpi.c`; `exclusion_base`/`exclusion_limit` come from ACPI IVRS.
- Checked `fill_qpt()` (`iommu_map.c:770-821`): `level` starts at `hd->arch.amd.paging_mode - 1 <= 5 < IOMMU_MAX_PT_LEVELS (6)`.
- Leads produced: `X44-0157-05` (missing `page_sizes` bound in coalescing loop).

### (b) Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all table indexing in `clear_iommu_pte_present:46`, `set_iommu_pte_present:90`, `set_iommu_ptes_present:124`, `iommu_pde_from_dfn:300`, and `amd_iommu_print_entries:574`: every index comes from `pfn_to_pde_idx()`, which uses bitwise masking (`& 0x1ff`) rather than a conditional bounds check, preventing speculative out-of-bounds indexing past the 512-entry page table.
- Checked `dt[dev_id]` in `amd_iommu_print_entries:559,565,566`: `dev_id` is extracted from hardware event log `entry[0]` (`MASK_EXTR(..., 0xffff)`), constrained by IOMMU `DevTabBase.Size`.
- Checked `ivrs_mappings[bdf]` and `ivrs_mappings[req]` in `amd_iommu_get_reserved_device_memory:705-707,732` and `amd_iommu_quarantine_init:835,854`: indexed by internal loop counter `bdf < ivrs_bdf_entries` or `get_dma_requestor_id()`, not a guest-supplied array index.
- Leads produced: none.

### (c) Guest memory read twice (double fetch) and guest copy helpers
- Checked the entire file for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`: `iommu_map.c` performs no direct guest-memory copies.
- Checked callback `func` passed to `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:725,733,745,757`), which resolves to `get_reserved_device_memory()` (`xen/common/memory.c:1227-1254` and `xen/common/compat/memory.c:27-54`): callers validate `guest_handle_okay()` / `compat_handle_okay()` before invocation (`memory.c:2003`, `compat/memory.c:390`) and only copy out via `__copy_to_guest_offset`.
- Checked non-atomic repeated reads of `dt[dev_id]` fields (`dt[dev_id].tv`, `dt[dev_id].pt_root`, `dt[dev_id].paging_mode`) in `amd_iommu_print_entries()` (`iommu_map.c:559,565,566`) without `iommu->lock` or `read_atomic()`.
- Leads produced: `X44-0157-03` (unlocked reads of DTE and page tables in `amd_iommu_print_entries`).

### (d) Locking: missing locks, lock order, lock dropped before state use, RCU, teardown races, UAF
- Checked `hd->arch.mapping_lock` in `amd_iommu_map_page()` (`iommu_map.c:413-480`) and `amd_iommu_unmap_page()` (`iommu_map.c:499-548`) against `iommu_free_pgtables()` (`xen/drivers/passthrough/x86/iommu.c:592-619`) and `iommu_queue_free_pgtable()` (`x86/iommu.c:707-718`): both functions drop `hd->arch.mapping_lock` (lines 471 and 539) before calling `queue_free_pt(hd, _mfn(old.mfn), old.next_level)` (lines 479 and 546), while `iommu_free_pgtables()` relies on `spin_barrier(&hd->arch.mapping_lock)` and then iterates `&hd->arch.pgtables.list` without `hd->arch.pgtables.lock`.
- Checked `amd_iommu_print_entries()` (`iommu_map.c:552-594`) called from `amd_iommu_irq_tasklet` (`iommu_init.c:574`): holds neither `iommu->lock` nor `hd->arch.mapping_lock`, and never validates `mfn_valid(pt_mfn)` across levels while another CPU can free and reallocate IOMMU page tables.
- Checked `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:710-723`): drops `pcidevs_lock()` at line 717 before calling `find_iommu_for_device(sbdf)` at line 720, which performs unsynchronized writes to `ivrs_mappings[sbdf.bdf]` (`pci_amd_iommu.c:53-59`).
- Checked `amd_iommu_set_root_page_table()` (`iommu_map.c:164-222`) and `amd_iommu_set_intremap_table()` (`iommu_map.c:224-244`): callers hold `iommu->lock` (`pci_amd_iommu.c:173,621`) or run single-threaded during `__init`.
- Checked `amd_iommu_quarantine_init()` / `_teardown()` (`iommu_map.c:823-896`): callers hold `pcidevs_lock()` (`pci.c:905,1605`), serializing transient `dom_io` `root_table` and `pgtables.list` use.
- Checked deferred page-table freeing via `iommu_queue_free_pgtable()` (`iommu_map.c:467,534`) against `iommu_dont_flush_iotlb` (`xen/common/memory.c:1024-1078`) and `amd_iommu_flush_iotlb_pages()` (`iommu_map.c:606-647`): hardware PDE-cache UAF when `IOMMU_FLUSHF_all` is dropped in `r44`.
- Leads produced: `X44-0157-01`, `X44-0157-02`, `X44-0157-03`, `X44-0157-04`.

### (e) Reference counts and page/mapping ownership: leaks and underflows on error paths
- Checked all `map_domain_page()` / `unmap_domain_page()` pairs across `iommu_map.c`: matched on every path except `set_iommu_ptes_present:129` (unreachable overflow guard omits `unmap_domain_page(table)`, which is a no-op for directmap pages on x86_64).
- Checked `iommu_alloc_pgtable()` / `iommu_queue_free_pgtable()` / `iommu_free_pgtables()` page ownership: pages are tracked on `hd->arch.pgtables.list` (not domain refcounted). Under `X44-0157-01`, `queue_free_pt()` after unlocking `mapping_lock` can remove and double-free a page already removed and freed by `iommu_free_pgtables()`.
- Checked `fill_qpt()` (`iommu_map.c:770-821`) and `amd_iommu_quarantine_init()` (`iommu_map.c:846-879`) OOM unwinding: all allocated pages are on `hd->arch.pgtables.list`, moved to `pdev->arch.pgtables_list` at line 874, and freed by `amd_iommu_quarantine_teardown()` at line 877.
- Leads produced: `X44-0157-01`.

### (f) Error paths leaving state half-updated
- Checked `iommu_pde_from_dfn()` (`iommu_map.c:315-320,350-355`): on mid-walk OOM after allocating/splitting a higher level, newly installed intermediate tables remain linked in the tree and owned by `hd->arch.pgtables.list`; `amd_iommu_map_page`/`unmap_page` call `domain_crash(d)`. For dom0, a leftover empty intermediate table later unmapped with `old.pr == 0` hits `amd_iommu_unmap_page:533` (`IOMMU_FLUSHF_all` without `IOMMU_FLUSHF_modified`), skipped by `amd_iommu_flush_iotlb_pages:619`.
- Checked `amd_iommu_reserve_domain_unity_map()` (`iommu_map.c:655`) called from `amd_iommu_quarantine_init()` (`iommu_map.c:853`): returns `0` immediately because `d == dom_io`, leaving quarantine page tables with no IVMD unity mappings (and in scratch-page mode, `fill_qpt()` maps IVMD addresses to the scratch page).
- Checked `amd_iommu_quarantine_init()` (`iommu_map.c:840-844`): when `scratch_page == false` and `unity_map != NULL`, first call allocates `root_table` without initializing `leaf_mfn` (`_mfn(0)`), and second call executes `clear_domain_page(pdev->arch.leaf_mfn)` on MFN 0.
- Checked `amd_iommu_quarantine_init()` (`iommu_map.c:871`): `page_to_mfn(pgs[0])` runs even if `fill_qpt()` failed with `pgs[0] == NULL`, followed by teardown at line 877 (previously assessed in `H2-public-fixes/verdicts.json` as `s1/0005`, boot/OOM-only).
- Checked `amd_iommu_set_root_page_table()` (`iommu_map.c:193-201`): returns `-EILSEQ` on unexpected `cmpxchg16b` mismatch without corrupting DTE.
- Leads produced: `X44-0157-04`, `X44-0157-06`, `X44-0157-07`.

### (g) Hypercall continuations and preemption
- Checked `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:694-768`): loops up to `ivrs_bdf_entries` (up to 65,536) with zero preemption checks, acquiring `pcidevs_lock()` and scanning `pseg->alldevs_list` on every BDF with `!iommu`.
- Checked `queue_free_pt()` (`iommu_map.c:379-397`): recursion depth bounded by `level <= 2` from `amd_iommu_map_page`/`unmap_page` (at most 1 + 512 = 513 tables since max `page_sizes` is 1G = L3).
- Checked `amd_iommu_quarantine_teardown()` (`iommu_map.c:893`): unpreempted `while (iommu_free_pgtables(dom_io) == -ERESTART)` loop, but only holds per-device quarantine tables (~5-10 pages) and is dom0-only.
- Checked `iommu_map()` / `iommu_unmap()` preemption interaction: `IOMMUF_preempt` is only passed by boot-time dom0 setup (`x86/iommu.c:375`, `dom0_build.c:130`).
- Leads produced: `X44-0157-02`.

### (h) `ASSERT()`-only checks (absent in release builds), `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Verified `# CONFIG_DEBUG is not set` in `r44/xen/.config`: all `ASSERT()` and `ASSERT_UNREACHABLE()` compile out.
- Checked `set_iommu_ptes_present:128` and `iommu_pde_from_dfn:282`: both `ASSERT_UNREACHABLE()` statements have explicit error returns (`return;` / `return 1;`).
- Checked `amd_iommu_map_page:410` and `amd_iommu_unmap_page:497`: `page_sizes` assertions compile out; `iommu_map()`/`iommu_unmap()` derive `order` from `mapping_order()`, though `iommu_unmap()` passes `flags | IOMMUF_order(order)` (currently `flags == 0` at all callers).
- Checked `BUG()` / `BUG_ON(!pt_mfn)` at `amd_iommu_map_page:459-460` and `amd_iommu_unmap_page:529-530`: unreachable because `hd->arch.mapping_lock` is continuously held since the deeper `iommu_pde_from_dfn()` walk succeeded along the same upper path.
- Checked `domain_crash(d)` at `amd_iommu_map_page:433,443` and `amd_iommu_unmap_page:512`: only crashes the target domain `d` on OOM or out-of-range DFN.
- Checked `flush_count:602` and `amd_iommu_flush_iotlb_pages:614-615`: assertions compile out, guarded by `iommu_iotlb_flush()` (`iommu.c:485-489`) and line 623.
- Leads produced: none.

### (i) Data copied to a guest not fully initialized
- Checked `iommu_map.c`: no direct guest copies; `get_reserved_device_memory()` (`memory.c:1242-1244`) initializes `struct xen_reserved_device_memory rdm = { .start_pfn = start, .nr_pages = nr }` with two 64-bit fields (no uninitialized padding).
- Checked host information returned by `amd_iommu_get_reserved_device_memory()` (`iommu_map.c:740-761`): exposes host ACPI IVMD and AMD IOMMU exclusion range PFNs to any unprivileged guest (previously noted in `EXP-U19/covered-clean.md:73`).
- Leads produced: `X44-0157-02` (combined with unprivileged DoS / `pcidevs_lock` contention).

### (j) 32-bit compat translation; PV, HVM, and PVH differences; other vCPUs
- Verified `# CONFIG_PV32 is not set` in `r44/xen/.config`; checked `xen/common/compat/memory.c:382-407` (`XENMEM_reserved_device_memory_map`), which calls `iommu_get_reserved_device_memory()` identically without an XSM check.
- Checked HVM/PVH vs PV differences: on AMD, `clear_iommu_hap_pt_share()` (`iommu_init.c:1474`) ensures `need_iommu_pt_sync(d)` is always true for HVM/PVH domains with `is_iommu_enabled(d)`, making all `amd_iommu_map_page`/`unmap_page`/`flush_iotlb_pages` paths active for Qubes HVM driver domains (`sys-net`, `sys-usb`).
- Checked cross-vCPU / cross-domain interactions: concurrent stubdom vs `domain_kill` (`X44-0157-01`), concurrent unprivileged vCPUs calling `XENMEM_reserved_device_memory_map` (`X44-0157-02`), and IRQ tasklet vs guest page-table freeing (`X44-0157-03`).
- Leads produced: `X44-0157-01`, `X44-0157-02`, `X44-0157-03`, `X44-0157-04`.

### (k) XSM: privileged operations reached without the right `xsm_*` check
- Verified `# CONFIG_XSM is not set` in `r44/xen/.config` (dummy policy in `xen/include/xsm/dummy.h`).
- Checked `XENMEM_reserved_device_memory_map` (`memory.c:1995-2020`): lacks any `xsm_*` check, allowing any unprivileged AppVM to reach `amd_iommu_get_reserved_device_memory()`.
- Checked all DTE, unity-map, and quarantine entry points (`amd_iommu_set_root_page_table`, `amd_iommu_set_intremap_table`, `iommu_dte_add_device_entry`, `amd_iommu_reserve_domain_unity_map`, `amd_iommu_reserve_domain_unity_unmap`, `fill_qpt`, `amd_iommu_quarantine_init`, `amd_iommu_quarantine_teardown`): gated behind dom0-only `XSM_PRIV` domctl/physdev checks or `__init` boot code.
- Checked `amd_iommu_map_page` / `amd_iommu_unmap_page` entry points: gated by `XSM_TARGET` (`memory.c:1592`, `memory.c:751`, `memory.c:1270`) and `XSM_DM_PRIV` (`domctl.c:441`), which permit self and stubdom-to-target operations by design.
- Leads produced: `X44-0157-02`.

### (l) Chunk XSA history (`xsa-history.tsv`: XSA-207, XSA-275, XSA-311, XSA-347, XSA-378, XSA-400, XSA-445)
- `XSA-207` (`8709b10c7f66`, on-demand root table allocation): checked `amd_iommu_map_page:421-435` and `iommu_free_pgtables`; fix complete.
- `XSA-275` (`1a7ffe466cd0`, missing IOTLB flush checks): checked `set_iommu_pte_present:93-95` (complete), but the flush-omission bug class recurs in `r44` via missing `XSA-537` (`xenmem_add_to_physmap` discarding `IOMMU_FLUSHF_all`) and `amd_iommu_flush_iotlb_pages:619` checking `IOMMU_FLUSHF_modified` before `IOMMU_FLUSHF_all` (`X44-0157-04`).
- `XSA-311` (`b4f042236ae0`, removal of dynamic `update_paging_mode`): checked `amd_iommu_domain_init` and `iommu_pde_from_dfn:280,290`; fix complete.
- `XSA-347` (`73f62c7380ed`, atomic PTE updates and deferred page-table freeing): PTE updates use `write_atomic`, but page-table teardown UAF/double-free recurs via `queue_free_pt()` after unlocking `mapping_lock` (`X44-0157-01`) and unlocked page-table walk in `amd_iommu_print_entries()` (`X44-0157-03`).
- `XSA-378` (`899272539cbe`, unity mapping on device reassignment): added `if ( d == dom_io ) return 0;` at `iommu_map.c:655`, which later broke `amd_iommu_quarantine_init:853` (`X44-0157-06`).
- `XSA-400` (`1fa6e9aa3623` atomic DTE update; `14dd241aad` per-device quarantine unity maps / CVE-2022-26361): DTE `cmpxchg16b` in `amd_iommu_set_root_page_table` is complete, but per-device AMD-Vi quarantine IVMD unity mapping (`iommu_map.c:853`) has been a no-op since introduction due to `iommu_map.c:655` (`X44-0157-06`).
- `XSA-445` (`fe1e4668b373`, quarantine page-table level mismatch): level calculation at line 826 is fixed, but `amd_iommu_quarantine_init:842` still clears uninitialized `leaf_mfn` (`_mfn(0)`) when `scratch_page=false` and `unity_map!=NULL` (`X44-0157-07`, duplicate of `EXP-U39-06`), and line 853 still fails to map IVMD regions (`X44-0157-06`).
- Leads produced: `X44-0157-01`, `X44-0157-03`, `X44-0157-04`, `X44-0157-06`, `X44-0157-07`.
