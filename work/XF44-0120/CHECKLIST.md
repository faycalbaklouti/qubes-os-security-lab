# Bug-Class Audit Checklist: X44-0120 (`xen/arch/x86/mm/p2m-ept.c:1-1488`)

Scope: all 31 functions and file-scope macros/comments in `xen/arch/x86/mm/p2m-ept.c:1-1488` (tree `r44`, Xen 4.22.0 + qubes-vmm-xen `main`).

## Scope Note Check (`scope.tsv`)
- `scope.tsv` marks `xen/arch/x86/mm/p2m-ept.c` class `G` ("memory ops: XENMEM_* and MMU hypercalls, p2m, page references and HAP for every qube; XENMEM_access_op only from the stub domain on its target; altp2m, PoD and nested p2m are off unless configured").
- Class `G` is accurate, but two details in the note need correction against `r44`:
  1. `XENMEM_access_op` (`xen/common/mem_access.c:50-56`) passes `xsm_mem_access(XSM_DM_PRIV, d)` for a stub domain targeting its HVM qube, but immediately rejects the call with `-ENODEV` at line 55 unless `vm_event_check_ring(d->vm_event_monitor)` is active. Enabling `d->vm_event_monitor` requires `XEN_DOMCTL_vm_event_op` (`xen/common/vm_event.c:700-708`), which is dom0-only (`xsm_domctl`) and off under Qubes OS defaults. Therefore a stub domain cannot reach `p2m-ept.c` via `XENMEM_access_op` under Qubes OS defaults.
  2. Additional guest/stubdom/driver-domain entry points reaching `p2m-ept.c` under Qubes defaults that `scope.tsv` omits: `HVMOP_get_mem_type` (`xen/arch/x86/hvm/hvm.c:5026-5079`, callable by any HVM/PVH qube on self and any stub domain on its target), `XEN_DMOP_set_mem_type` / `XEN_DMOP_map_mem_type_to_ioreq_server` / `XEN_DMOP_track_dirty_vram` / `XEN_DMOP_pin_memory_cacheattr` (stub domains), EPT violation / EPT misconfiguration / PML-full VM-exits, emulated MMIO/memory accesses (`hvm/emulate.c`, `hvm/mmio.c`), and MTRR `WRMSR` in driver domains (`sys-net`, `sys-usb` with `is_iommu_enabled(d)` and `cache_flush_permitted(d)`).
  3. `CONFIG_ALTP2M` is built into the Qubes Xen binary (`default y` in `xen/arch/x86/hvm/Kconfig:66-69`, `arch/x86/mm/altp2m.o` compiled), though altp2m remains inactive at runtime unless dom0 configures `altp2m.opts` at domain creation. Also Qubes `xen/.config` sets `CONFIG_CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio"`, so `opt_ept_exec_sp` defaults to enabled on Qubes builds.

## Class-by-Class Audit

### a. Sizes, counts and indices from a guest
- Checked all shift widths, table index derivations, range bounds, and MFN/GFN arithmetic:
  - `ept_set_entry` (`802-803`, `823-826`, `855`, `912`, `963-966`): validates alignment `fn_mask & ((1UL << order) - 1)`, guest physical width `(u64)gfn >> ((ept->wl + 1) * EPT_TABLE_ORDER)`, and `order % EPT_TABLE_ORDER == 0`; verified all callers of `p2m->set_entry` pass `order` in `{0, 9, 18}` (never `>= 64`). `max_mapped_pfn` update (`964-966`) cannot overflow because `gfn < (1UL << 36)` and `gfn` is aligned to `1UL << order`.
  - `ept_next_level` (`322-329`, `362`): `u32 index = *gfn_remainder >> shift;` relies on callers bounding `gfn < (1UL << ((ept->wl + 1) * 9))`; verified callers (`ept_set_entry:824`, `ept_get_entry:1029`, `ept_invalidate_emt_range` via `change_type_range` clipping to `max_mapped_pfn`, `ept_dump_p2m_table` up to `max_mapped_pfn`). If ever called with `gfn >= (1UL << 59)`, `u32` truncation would wrap `index`, though all existing callers cap `gfn <= max_mapped_pfn < (1UL << 36)`.
  - `ept_invalidate_emt_range` (`419-461`) and `ept_change_entry_type_range` (`1186-1220`): verified range decomposition stays within one table at level `i`, terminates in at most `2 * (wl + 1) = 8` steps, and `end_gfn + 1` / `start_gfn - 1` cannot overflow/underflow due to guards at lines `1201` and `1211`.
  - `epte_get_entry_emt` (`494-506`, `519-534`): bitmask `mfn_x(mfn) | ((1UL << order) - 1)` avoids `INVALID_MFN` wraparound; loop `mfn_add(mfn, i)` at `519-525` would wrap on `INVALID_MFN` with `order > 0`, but `ept_set_entry:933-940` only calls `epte_get_entry_emt` on present entries and asserts `BUG_ON(mfn_eq(mfn, INVALID_MFN))`, while `resolve_misconfig` only calls it on present entries.
  - `ept_get_entry` (`1029-1036`, `1045`, `1072`, `1104-1107`): `gfn > p2m->max_mapped_pfn` bounds `gfn` before indexing; `split_mfn` shift `1 << (i * 9)` has `i` in `{1, 2}` (within 32-bit int).
  - `ept_walk_table` (`1132`, `1145-1155`): `gfn > p2m->max_mapped_pfn` bounds `index < 512`.
  - `ept_vcpu_flush_pml_buffer` (`1394-1415`): `pml_idx` is bounded into `[0, NR_PML_ENTRIES)` (`NR_PML_ENTRIES = 512`) before indexing `pml_buf[pml_idx]`.
- Leads produced: none.

### b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked all array/pointer indexing derived from guest-controlled values in `p2m-ept.c:1-1488`:
  - `ept_next_level:329` (`(*table) + index`), `ept_invalidate_emt_range:440,463` (`&table[index]`), `resolve_misconfig:641` (`&epte[i]`, masked with `& 511`), `ept_set_entry:855,912` (`table + (gfn_remainder >> ...)`), `ept_get_entry:1045,1073` (`table[gfn_remainder >> ...]`), `ept_walk_table:1146` (`table + index`).
- Checked how Xen uses `array_index_nospec()` across `xen/arch/x86/mm/`: Xen uses it for altp2m view indices (`p2m-ept.c:1581,1588,1589`, `altp2m.c`, `mem_access.c`) and `memaccess[]` lookup (`p2m.c:2244`), and does not use `array_index_nospec()` for p2m/EPT GFN table-offset indexing in `p2m-pt.c` (`p2m_find_entry`) or `p2m-ept.c`. Note that `ept_get_entry:1045` and `ept_next_level:324-329` do not mask `index` with `& (EPT_PAGETABLE_ENTRIES - 1)` after `if ( gfn > p2m->max_mapped_pfn )` (unlike `resolve_misconfig:640`), so speculative execution past `1029` could index past `table`, though this matches Xen's pattern in `p2m-pt.c`.
- Leads produced: none.

### c. Guest memory double fetch / `copy_*_guest` / `guest_handle_okay`
- Checked the entire chunk for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_*`: none exist in `p2m-ept.c:1-1488` (all guest buffers are copied by upstream hypercall handlers before calling p2m hooks).
- Checked hypervisor-memory double-fetch / non-atomic re-reads of concurrently modified EPT entries:
  - `ept_get_entry` (`1045`, `1075-1108`): reads live `*ept_entry` eight times without `atomic_read_ept_entry()` while called locklessly via `get_gfn_query_unlocked()`.
  - `ept_walk_table` (`1148-1157`): reads live `ept_entry->epte`, checks `is_epte_present(ept_entry)` and `is_epte_superpage(ept_entry)`, and re-reads `ept_entry->mfn` for `map_domain_page()` without `p2m_lock` or `atomic_read_ept_entry()`.
- Leads produced: `X44-0120-01`, `X44-0120-02`.

### d. Locking, RCU, teardown races, and use-after-free
- Checked every function's locking contract, lock ordering (`p2m` -> `altp2m` -> `paging`), `map_domain_page`/`unmap_domain_page` pairing, and teardown/freeing lifetime:
  - `ept_get_entry` (`1008-1117`) and `ept_next_level` (`313-364`): invoked completely locklessly via `get_gfn_query_unlocked()` (`xen/arch/x86/include/asm/p2m.h:541-548`) from `hvmop_get_mem_type` (`hvm.c:5054`, which uses `rcu_lock_domain_by_any_id` without checking `d->is_dying`), `hvm/emulate.c:353,1855,1937,2016,2017,2157`, `hvm/mmio.c:16`, and `vmx.c:3911,3941`. Races with `p2m_teardown` (`p2m-basic.c:148-193` -> `hap_free` -> immediate `free_domheap_page` on dying domains without waiting for lockless readers) and with `ept_set_entry` -> `ept_free_entry` -> `hap_free_p2m_page` (reallocating freed EPT tables into log-dirty nodes/bitmaps or other EPT levels while `ept_get_entry` still walks them with IRQs enabled).
  - `ept_walk_table` (`1119-1168`): called from `ept_handle_violation:3953` without `p2m_lock` or `atomic_read_ept_entry`, racing with concurrent `ept_set_entry`/`ept_free_entry` on multi-vCPU guests.
  - `ept_set_entry` (`970-995`) + `ept_sync_domain` (`1268-1286`): verified `p2m_free_ptp` (`p2m.c:486`) forces `p2m_tlb_flush_sync(p2m)` before returning pages to the HAP pool, preventing hardware EPT cache UAF under `defer_flush`. Verified `iommu_dont_flush_iotlb` is only set in `xenmem_add_to_physmap` (4K only, `target == 0`, so `ept_free_entry` does not free intermediate tables).
  - `ept_set_ad_sync` (`1293-1321`), `ept_enable_hardware_log_dirty` (`1353-1360`), `ept_disable_hardware_log_dirty` (`1362-1369`), `ept_vcpu_flush_pml_buffer` (`1379-1442`): verified lock ordering (`hostp2m` -> `altp2m`, `p2m` -> `paging`) and domain-pause preconditions.
  - `ept_invalidate_emt_subtree` (`375-383`): maps `mfn` before checking `if ( !level ) return false;`, which would leak a domain-page mapping if `level == 0` were ever passed, though all callers pass `level >= 1`.
- Leads produced: `X44-0120-01`, `X44-0120-02`.

### e. Reference counts and per-entry accounting (`p2m_entry_modify`, `ioreq.entry_count`, `nr_foreign`, `get_page`/`put_page`)
- Checked `atomic_write_ept_entry` (`45-49`), `ept_free_entry` (`229-245`), `resolve_misconfig` (`675`, `712`, `727`, `742`), and `ept_set_entry` (`901`, `956`, `994-995`) against `p2m_entry_modify` (`asm/p2m.h:1045-1117`):
  - `p2m_entry_modify` only updates `p2m->ioreq.entry_count` and `p2m->nr_foreign` / foreign page refcounts when `level == 1` (EPT target 0, 4K).
  - When `ept_set_entry` is called with `target > 0` (`PAGE_ORDER_2M` or `PAGE_ORDER_1G`) over an existing L2/L3 non-leaf entry pointing to an L1 table, `atomic_write_ept_entry(..., target)` passes `level = target + 1 >= 2` (skipped by `p2m_entry_modify`), and `ept_free_entry` frees the L1 page table without inspecting its 512 leaf entries.
  - `p2m_add_page` (`p2m.c:656-758`, reached by `XENMEM_populate_physmap` with `extent_order = 9` or `XENMEM_exchange`) blocks `p2m_is_special(ot)` (`p2m_map_foreign`, grants, `p2m_mmio_direct`), so foreign page refcounts are protected on `p2m_add_page`, but `p2m_ioreq_server` is in `P2M_RAM_TYPES` and NOT in `P2M_SPECIAL_TYPES`, allowing an unprivileged HVM guest + stubdom to overwrite an L1 table containing `p2m_ioreq_server` entries at 2M order and permanently leak `p2m->ioreq.entry_count`.
- Leads produced: `X44-0120-03`.

### f. Error paths leaving state half-updated
- Checked every error/OOM return path across the chunk:
  - `ept_set_middle_entry` (`206-208`): returns `NULL` cleanly on `INVALID_MFN`.
  - `ept_split_super_page` (`262-296`): on OOM midway through a 1G->4K split, installs `new_ept` into caller-local `*ept_entry` and returns `false` so callers (`ept_invalidate_emt_range:444`, `resolve_misconfig:718`, `ept_set_entry:894`) free the partially allocated subtree via `ept_free_entry` without freeing live superpage RAM or leaking table pages.
  - `ept_next_level` (`336-358`): on non-PoD superpages with `r=w=x=0` (`!is_epte_present`), `read_only=0` overwrites the superpage with an empty middle table instead of splitting, silently losing the other 511 subpage mappings while leaving M2P entries intact.
  - `ept_set_entry` (`956-1002`): if `atomic_write_ept_entry` fails (`rc != 0`), clears `old_entry.epte = 0` so `old_entry` is not freed and skips `entry_written` / `max_mapped_pfn` / altp2m propagation. Note minor quirk: on the superpage-split branch (`883-913`), `old_entry` remains zeroed so `new_entry.suppress_ve` (`953-954`) defaults to `1` instead of inheriting the split entry's `suppress_ve` when `sve == -1`.
  - `resolve_misconfig` (`708-721`): on 1G->2M success followed by 2M->4K split OOM, the installed 2M entries remain valid with `emt = MTRR_NUM_TYPES`, `epte` is unmapped at `755`, and `-ENOMEM` is returned.
  - `ept_p2m_init` (`1472-1473`): returns `-ENOMEM` on `zalloc_cpumask_var` failure (caller `p2m_reset_altp2m` in `altp2m.c:338` ignores the return value, outside this chunk).
- Leads produced: `X44-0120-04`.

### g. Hypercall continuations and preemption
- Checked all loops in `p2m-ept.c:1-1488` for unbounded work without preemption:
  - `ept_set_middle_entry` (`212`), `ept_free_entry` (`239`, depth <= 2 for order <= 18 -> <= 513 pages), `ept_split_super_page` (`268`, depth <= 2 for 1G->4K -> <= 513 pages), `ept_invalidate_emt_subtree` (`385`, 512 entries), `ept_invalidate_emt_range` (`461`, <= 512 entries), `resolve_misconfig` (`654`, 512 entries at L0), `ept_change_entry_type_range` (`1193`, <= 8 iterations), `ept_vcpu_flush_pml_buffer` (`1415`, <= 512 entries).
  - `epte_get_entry_emt` (`519-525`): iterates `1UL << order` checking `is_special_page()` for domains with `is_iommu_enabled(d) || cache_flush_permitted(d)`; for `order == 18` (1 GiB superpage), this runs 262,144 iterations synchronously under `p2m_lock` (~1-3 ms on a 1 GiB mapping), bounded by `PAGE_ORDER_1G` (18) and only reachable on 1 GiB mappings.
- Leads produced: none.

### h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked all 34 `ASSERT`/`ASSERT_UNREACHABLE`/`BUG_ON` sites in `p2m-ept.c:1-1488` (recall `CONFIG_DEBUG` is off in Qubes Xen, so all `ASSERT`s compile out):
  - `BUG_ON(mfn_eq(mfn, INVALID_MFN))` at `ept_set_entry:940`: only reached when `is_epte_present(&new_entry)` is true; `p2m_allows_invalid_mfn(p2mt)` includes `p2m_mmio_direct`, `p2m_populate_on_demand`, and `P2M_PAGING_TYPES`. PoD and paging types have `r=w=x=0` (`!is_epte_present`), and `p2m_mmio_direct` callers (`map_mmio_regions`, `vpci`, `emulate.c`, `vmx.c`) bound MFNs to physical address widths far below `INVALID_MFN` (`~0UL`).
  - `ASSERT(entry->w || !is_epte_superpage(entry))` at `ept_p2m_type_to_flags:109`: enforced in `set_mmio_p2m_entry` (`p2m.c:1187-1190`) which forces 4K order whenever an MMIO range overlaps `mmio_ro_ranges`.
  - `ASSERT(index < EPT_PAGETABLE_ENTRIES)` at `ept_next_level:327`: enforced in callers (`ept_set_entry:824`, `ept_get_entry:1029`, `change_type_range:869-881`).
  - `ASSERT(atomic_read(&p2m->domain->pause_count))` at `1326, 1344, 1374`: verified callers pause domain (`hap.c:98, 121`, `paging_log_dirty_enable/disable`).
  - `ASSERT(e.sa_p2mt != p2m_ioreq_server)` at `resolve_misconfig:691`: holds because `p2m_ioreq_server` is only created at 4K order (`p2m_entry_modify` enforces `BUG_ON(level > 1 && nt == p2m_ioreq_server)`).
  - `ept_p2m_type_to_flags:165-177` (`p2m_access_w`, `p2m_access_wx`): setting `r=0, w=1` creates a hardware EPT misconfiguration -> `ept_handle_misconfig` returns false -> `domain_crash(d)` (only crashes the target guest, and requires `vm_event_monitor`/`altp2m`, off in Qubes).
- Leads produced: none (no host `BUG_ON`/`panic` reachable from guest/stubdom/driver domain).

### i. Uninitialised data copied to a guest
- No structures are copied to a guest directly in `p2m-ept.c:1-1488`. All hypervisor-allocated EPT tables are zero-initialized via `hap_alloc` -> `clear_domain_page`, and local `ept_entry_t` variables (`old_entry`, `new_entry`, `new_ept`) are zero-initialized before bitfield assignment.
- Leads produced: none.

### j. 32-bit compat translation; PV/HVM/PVH differences; other vCPUs' state
- `p2m-ept.c` is x86-64 Intel EPT only (used for HVM and PVH guests; PV guests do not use EPT; `CONFIG_PV32` is off).
- Checked cross-vCPU state:
  - `epte_get_entry_emt:491-492`: falls back to `d->vcpu[0]` when `current->domain != d` (e.g. stubdom modifying target domain EPT), checking `d->vcpu` and `v` for NULL (`572`).
  - `resolve_misconfig:760-761` and `ept_handle_misconfig:779-785`: sets `ept_spurious_misconfig = 1` across all vCPUs under `p2m_lock` to handle concurrent EPT misconfig exits on multiple vCPUs.
  - Cross-vCPU races during lockless `ept_get_entry` and `ept_walk_table` are tracked under `X44-0120-01` and `X44-0120-02`.
- Leads produced: `X44-0120-01`, `X44-0120-02`.

### k. XSM checks for stub domains and driver domains
- `p2m-ept.c` contains no `xsm_*` hooks itself; checked all upstream callers reachable by stub domains (`XSM_DM_PRIV` / `XSM_TARGET`) and driver domains (`has_arch_io_resources` / `is_iommu_enabled` / `cache_flush_permitted`):
  - Stub domains reach `p2m-ept.c` via `XEN_DMOP_set_mem_type`, `XEN_DMOP_map_mem_type_to_ioreq_server`, `XEN_DMOP_track_dirty_vram`, `XEN_DMOP_pin_memory_cacheattr` (`xsm_dm_op(XSM_DM_PRIV, d)`), and `HVMOP_get_mem_type` (`xsm_hvm_param(XSM_TARGET, d, ...)` — notably using `rcu_lock_domain_by_any_id` without a live-domain check).
  - `XENMEM_access_op` (`xsm_mem_access(XSM_DM_PRIV, d)`) is additionally gated on `vm_event_check_ring(d->vm_event_monitor)` which requires dom0 `XEN_DOMCTL_vm_event_op`.
  - `ept_p2m_type_to_flags:159-160` (`p2m_access_r_pw`) bypasses p2m-type write protection (`entry->w == 0`) by setting `entry->pw = 1` unconditionally, breaking read-only type enforcement whenever `p2m_access_r_pw` is configured.
- Leads produced: `X44-0120-01`, `X44-0120-03`, `X44-0120-05`.

### l. Chunk's own XSA history (`xsa-history.tsv`)
- Reviewed all 8 XSAs recorded in `xsa-history.tsv` for `xen/arch/x86/mm/p2m-ept.c`:
  - `XSA-60` (`1c84d04673`, UC/MTRR handling): verified `epte_get_entry_emt` enforces `mmio_ro_ranges` UC+IPAT, `p2m_mmio_direct` UC, special pages WB+IPAT, and `valid_mtrr_type` filtering on guest MTRRs.
  - `XSA-125` (`c3c756bde3`, large MMIO mappings / RO MMIO): verified `set_mmio_p2m_entry` (`p2m.c:1187-1190`) and `epte_get_entry_emt:495-506` force 4K splits on `mmio_ro_ranges` overlap.
  - `XSA-304` (`59e89cdabc`, CVE-2018-12207 non-executable superpages): verified `ept_p2m_type_to_flags:189-190` clears `entry->x` on superpages when `!exec_sp` (note Qubes sets `ept=exec-sp` in `CONFIG_CMDLINE`; also note that when `!exec_sp` IS active, `p2m_access_x` on a superpage produces `r=w=x=0`, feeding into `X44-0120-04`).
  - `XSA-321` (`c23274fd04`, IOMMU cache flush when sharing EPT): checked every EPT write path (`atomic_write_ept_entry:63-64`, `ept_split_super_page:288-289`, `ept_next_level:350-351`); every caller setting `new.recalc=1` only touches `emt`/`recalc` (ignored by VT-d) and never changes `mfn`/`sp`/`r`/`w`. Fix is complete in this chunk.
  - `XSA-328` (`1104288186`, `ept_set_middle_entry` / `ept_next_level` adjustments): re-checking this exact fix site revealed that converting `if ( is_epte_superpage(&e) )` to `else if ( is_epte_superpage(&e) )` under `if ( !is_epte_present(&e) )` in `ept_next_level:336-358` preserved the pre-existing ordering where non-present checks precede superpage checks, leaving non-PoD non-present superpages (`r=w=x=0`, `sp=1`) mishandled (`X44-0120-04`).
  - `XSA-346` (`83432adeb8`, `iommu_dont_flush_iotlb` in `ept_set_entry:977`): verified `iommu_dont_flush_iotlb` is only enabled in `xenmem_add_to_physmap` (4K mappings only, `target == 0`), so `ept_free_entry` cannot free intermediate tables while IOTLB flush is suppressed.
  - `XSA-366` / `XSA-378` (`d1bb6c97c3`, `p2m_access_t` passed to `p2m_get_iommu_flags` in `ept_set_entry:808,927`): verified `p2m_mmio_direct` propagates `p2m_access_t` into IOMMU flags; note `p2m_ram_rw` still ignores `p2m_access_t` in `p2m_get_iommu_flags`, so `ept_set_entry:926-929` skips `iommu_iotlb_flush` when only `p2ma` changes on `p2m_ram_rw` with shared EPT/VT-d (relevant only when `mem_access` is active).
- Leads produced: `X44-0120-04`.
