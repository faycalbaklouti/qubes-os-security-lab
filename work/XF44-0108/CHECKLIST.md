# Bug-Class Checklist — X44-0108 (`xen/arch/x86/include/asm/p2m.h:1-1134`)

Scope note cross-check (`scope.tsv` vs `r44` code):
- `scope.tsv` class `G` is accurate: HVM/PVH qubes, PV64 stubdomains, and driver domains (`sys-net`, `sys-usb`) reach inline functions in this header.
- `scope.tsv` says `"XENMEM_access_op only from the stub domain on its target"`. In `xen/common/mem_access.c:50-56`, `mem_access_memop()` passes `xsm_mem_access(XSM_DM_PRIV, d)` for a stubdom, but line 55 immediately rejects with `-ENODEV` unless `vm_event_check_ring(d->vm_event_monitor)` is active (requiring dom0-only `XEN_DOMCTL_vm_event_op`). Under Qubes defaults, `XENMEM_access_op` does not reach P2M updates.
- Conversely, `scope.tsv` omits `HVMOP_get_mem_type` (`xen/arch/x86/hvm/hvm.c:5026`, gated only by `xsm_hvm_param(XSM_TARGET, d, ...)` with no `d->is_dying` or `vm_event` check) and `XEN_DMOP_set_mem_type` / `XEN_DMOP_map_mem_type_to_ioreq_server` (`xen/arch/x86/hvm/dm.c:218,397`, gated by `XSM_DM_PRIV`), both reachable by a PV64 stubdom on its HVM target under Qubes defaults.
- `scope.tsv` is accurate that `altp2m` (`libxl_x86.c:831`, `libxl_create.c:485-492`, `d->nr_altp2m == 0`), `PoD`, and `nested p2m` are off unless configured.

## a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked bitmask shifts `P2M_ALLOC`/`P2M_UNSHARE` (`p2m.h:74-75`), `p2m_to_mask(_t)` (`p2m.h:78`, valid `p2m_type_t` values 0..15), and `POD_LAST_SUPERPAGE` (`p2m.h:335`, 64-bit unsigned).
- Checked `p2m_flags_to_type()` (`p2m.h:831-845`): `(flags >> 12) & 0x7f` matches `p2m_type_to_flags()` (`p2m-pt.c:60`), which only encodes `p2m_type_t` 0..15 (except under UAF of a freed NPT page in `X44-0108-01`, where arbitrary PTE bits can yield 0..127 and cause a shift >= 64 in `p2m_to_mask`).
- Checked 64-bit `unsigned long gfn` conversions via `_gfn(gfn)` in `get_gfn_type_access`, `get_gfn_type`, `put_gfn`, `get_gfn_query_unlocked`, `get_page_from_gfn`, `p2m_recalc_type_range`, `p2m_recalc_type` (`p2m.h:493-574,847-867`): no 32-bit truncation on x86_64.
- Checked `struct p2m_domain` counters: `defer_flush` (`unsigned int`, bounded by recursive `p2m_lock` depth), `pod.count`/`pod.entry_count` (`long`), `ioreq.entry_count` (`unsigned long`), `nr_foreign` (`unsigned long`).
- Checked `p2m_get_altp2m`/`p2m_set_altp2m` index width (`uint16_t p2midx` zero-extended to `unsigned int`, checked against `INVALID_ALTP2M` and `v->domain->nr_altp2m`).
- Checked `p2m_entry_modify()` (`p2m.h:1045-1117`): `level != 1` skips decrementing `p2m->ioreq.entry_count` when an L1 table containing `p2m_ioreq_server` entries is replaced by a 2MB/1GB superpage, permanently over-counting `p2m->ioreq.entry_count`; `p2m_map_foreign` count check at `p2m.h:1101` uses `<= (ci & PGC_allocated ? 2 : 1)` which fails on `relinquish_p2m_mapping()`.
- Leads produced: `X44-0108-02`, `X44-0108-03` (and secondary UB shift under `X44-0108-01`).

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing site in `p2m.h`:
  - `get_page_from_gfn()` (`p2m.h:572-573`): `mfn_to_page(_mfn(gfn))` computes pointer arithmetic; `mfn_valid(_mfn(gfn))` delegates to `__mfn_valid()` (`xen/common/pdx.c:52`), which uses `evaluate_nospec(invalid)` before `test_bit(..., pdx_group_valid)` and `get_page(page, d)`.
  - `mfn_to_gfn()` (`p2m.h:580`): `get_gpfn_from_mfn(mfn_x(mfn))` indexes `machine_to_phys_mapping[]`, but all 5 callers pass validated Xen/domain MFNs, never unvalidated guest input.
  - `p2m_get_altp2m()` (`p2m.h:904`) and `p2m_set_altp2m()` (`p2m.h:922`): index `v->domain->arch.altp2m_p2m[index/idx]` after `BUG_ON(idx >= v->domain->nr_altp2m)` without `array_index_nospec(..., v->domain->nr_altp2m)`, unlike all other `altp2m_p2m[]` index sites (`altp2m.c`, `mem_access.c`, `p2m-ept.c`). Under Qubes defaults `altp2m` is disabled (`d->nr_altp2m == 0`), and all `p2m_set_altp2m` hypercall callers hold `altp2m_list_lock(d)` (which issues a serializing lock/barrier) prior to calling `p2m_set_altp2m()`.
- Leads produced: none.

## c. Guest memory double fetch, unchecked `copy_*_guest` / `__copy_*` / `guest_handle_okay`
- Checked all 1,134 lines of `p2m.h`: no `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_*` calls exist in this header.
- Checked `ACCESS_ONCE(pg->count_info)` at `p2m.h:1093`: reads hypervisor `struct page_info`, not guest memory.
- Note: non-atomic repeated reads of hypervisor P2M PTEs in `p2m_pt_get_entry()` and `ept_get_entry()` when entered unlocked via `get_gfn_query_unlocked()` are tracked under class d (`X44-0108-01`).
- Leads produced: none.

## d. Locking, lock order, dropped locks, RCU, teardown races, use-after-free
- Checked `get_gfn_query_unlocked()` (`p2m.h:541-548`): calls `_get_gfn_type_access(p2m_get_hostp2m(d), _gfn(gfn), t, &a, 0, NULL, 0)` with `locked = 0`, acquiring neither `p2m_lock` nor `p2m_read_lock`. Races with:
  1. `p2m_teardown(p2m_get_hostp2m(d), false, preempted)` (`xen/arch/x86/mm/p2m-basic.c:148`) during `domain_kill(d)` while a stubdomain invokes `HVMOP_get_mem_type` (`xen/arch/x86/hvm/hvm.c:5054`), causing `hap_free()` (`xen/arch/x86/mm/hap/hap.c:267`) to call `free_domheap_page(pg)` immediately on L3/L2/L1 P2M tables still being walked by `ept_get_entry()` / `p2m_pt_get_entry()`.
  2. Concurrent `p2m_pt_set_entry()` (AMD NPT) / `ept_set_entry()` (Intel EPT) modifying PTEs while another vCPU calls `get_gfn_query_unlocked()` (`hvmemul_*`, `subpage_mmio_accept`, `get_pat_flags`, `hvmop_get_mem_type`), causing non-atomic double-reads of `*l3e`/`*l2e` in `p2m_pt_get_entry()` (`p2m-pt.c:831-905`) and `*ept_entry` in `ept_get_entry()` (`p2m-ept.c:1075-1108`).
- Checked `_get_gfn_type_access()` (`p2m.h:467-482`), `get_gfn_type_access()` (`p2m.h:493-498`), `get_gfn_type()` (`p2m.h:501-506`), and `put_gfn()` (`p2m.h:517-524`): host p2m lock/unlock symmetry holds across translated vs non-translated domains (`d->arch.p2m` is non-NULL whenever `PG_translate` is set). Noted out-of-chunk caller defect at `xen/arch/x86/mm/p2m.c:416` (`p2m_get_page_from_gfn` calls `put_gfn(p2m->domain, ...)` instead of `p2m_put_gfn(p2m, ...)`).
- Checked `p2m_recalc_type_range()` (`p2m.h:847-860`): `p2m->ioreq.server != NULL` is read without `p2m->ioreq.lock` but never dereferenced; `p2m_is_logdirty_range()` uses `rangeset` read locking and handles `NULL` rangeset.
- Checked `p2m_entry_modify()` (`p2m.h:1045-1117`): called under `p2m_lock` (and `paging_lock` in `write_p2m_entry`); `p2m->ioreq.entry_count` is updated with `++`/`--` while `p2m_set_ioreq_server`/`dm.c`/`hap.c` read it via `read_atomic()`.
- Leads produced: `X44-0108-01`.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, RCU, grant/foreign/ioreq counts)
- Checked `get_page_from_gfn()` (`p2m.h:561-574`): translated path delegates to `p2m_get_page_from_gfn()`, non-translated path guards `get_page(page, d)` with `mfn_valid(_mfn(gfn))`; no ref leak or underflow.
- Checked `p2m_set_altp2m()` (`p2m.h:908-925`): `atomic_dec(&orig->active_vcpus)` paired with `atomic_inc(&altp2m_p2m[idx]->active_vcpus)` after `idx == p2midx` check and `BUG_ON(!orig)`.
- Checked `p2m_entry_modify()` (`p2m.h:1045-1117`):
  - `level != 1` early return at line 1052 leaks `p2m->ioreq.entry_count` when a superpage replaces an L1 table holding `p2m_ioreq_server` entries (`p2m_add_page` with `page_order = 9`).
  - `p2m_map_foreign` removal check at line 1101 fails with `-EILSEQ` on `relinquish_p2m_mapping()` (`p2m.c:2163`), leaving the foreign page ref held and preventing teardown.
  - On `-EILSEQ` failure in `switch (ot)` (`p2m.h:1105`), any `page_get_owner_and_reference(nfn)` + `p2m->nr_foreign++` or `p2m->ioreq.entry_count++` performed in `switch (nt)` is not rolled back.
- Leads produced: `X44-0108-02`, `X44-0108-03`.

## f. Error paths leaving state half-updated
- Checked every function with error returns in `p2m.h`:
  - `p2m_entry_modify()` (`p2m.h:1055-1116`): mutates `p2m->ioreq.entry_count` or acquires a page ref and increments `p2m->nr_foreign` in `switch (nt)` before validating and decrementing in `switch (ot)`, where returning `-EILSEQ` at line 1105 leaves `switch (nt)` changes un-reverted. (Currently no caller passes both `nt in {p2m_ioreq_server, p2m_map_foreign}` and `ot == p2m_map_foreign` with `nfn != ofn`.)
  - All other built inline functions in `p2m.h` perform no multi-step state mutations with mid-way error returns.
- Leads produced: `X44-0108-03`.

## g. Hypercall continuations and preemption
- Checked all 1,134 lines of `p2m.h`: no loops, unbounded scans, or hypercall continuations live inside `p2m.h`.
- Checked downstream effect: leaking `p2m->ioreq.entry_count` via `X44-0108-02` causes `XEN_DMOP_map_mem_type_to_ioreq_server(flags=0)` (`xen/arch/x86/hvm/dm.c:423`) to scan up to `p2m->max_mapped_pfn`, though that loop checks `hypercall_preempt_check()` every 256 GFNs.
- Leads produced: none (secondary effect noted in `X44-0108-02`).

## h. `ASSERT()`-only checks (gone in release builds) and `BUG()`/`BUG_ON()`/`domain_crash()`/`panic()` paths
- Verified Qubes `xen/.config` has `# CONFIG_DEBUG is not set` (`NDEBUG` defined), so all `ASSERT()` and `ASSERT_UNREACHABLE()` compile out while `BUG_ON()` remains fatal (`ud2`).
- Checked every site in `p2m.h`:
  - `p2m.h:602` (`_altp2m_get_effective_entry`), `p2m.h:760` (`p2m_pod_offline_or_broken_replace`): `not-built`.
  - `p2m.h:902` (`p2m_get_altp2m`), `p2m.h:912,918` (`p2m_set_altp2m`): `BUG_ON`s are `unreachable` under Qubes defaults (`altp2m` disabled); even if enabled, callers validate `idx < nr_altp2m` and initialize `p2midx = 0`.
  - `p2m.h:1000` (`p2m_access_to_iommu_flags`): `ASSERT_UNREACHABLE()` followed by fail-closed `return 0;`.
  - `p2m.h:1049,1050` (`p2m_entry_modify`): `BUG_ON(!level)` and `BUG_ON(level > 1 && (nt == p2m_ioreq_server || nt == p2m_map_foreign))` — verified all callers pass `level >= 1` (`level + 1` in EPT, `level` in PT) and `PAGE_ORDER_4K` (`level = 1`) whenever setting `p2m_ioreq_server` or `p2m_map_foreign`.
  - `p2m.h:1068` (`p2m_entry_modify`): `ASSERT_UNREACHABLE()` followed by fail-closed `return -EILSEQ;`.
  - `p2m.h:1086` (`p2m_entry_modify`): `ASSERT(p2m->ioreq.entry_count > 0)` is compiled out in release builds; no underflow path was found (only over-count leak in `X44-0108-02`).
  - `p2m.h:1104` (`p2m_entry_modify`): `ASSERT_UNREACHABLE()` + `return -EILSEQ;` is triggered by `relinquish_p2m_mapping()` (`p2m.c:2163`) on a dying translated domain with foreign RAM mappings (panics debug builds, returns `-EILSEQ` and permanently wedges teardown on Qubes release builds).
- Leads produced: `X44-0108-03`.

## i. Uninitialized data copied to a guest
- Checked all functions in `p2m.h`: no `copy_to_guest` calls exist in this header.
- Checked `_get_gfn_type_access()` (`p2m.h:471-479`): leaves `*a` and `*page_order` unwritten on the `!p2m || !paging_mode_translate(p2m->domain)` path. Verified all PV-reachable callers (`get_gfn_type`, `get_gfn_query_unlocked`) pass a local `p2m_access_t a` that is never read and `page_order = NULL`; all callers reading `*a` or `*page_order` (`hvm_hap_nested_page_fault`, `p2m_altp2m_*`, `nestedhap_walk_L0_p2m`, `relinquish_p2m_mapping`, `p2m_get_page_from_gfn`) run only on translated domains with non-NULL `p2m`.
- Leads produced: none.

## j. 32-bit compat translation; PV vs HVM vs PVH paths; other vCPUs
- Verified `# CONFIG_PV32 is not set` and `CONFIG_COMPAT=y` in `xen/.config`; `p2m.h` inline helpers operate on widened 64-bit `unsigned long` / `gfn_t` / `mfn_t` after compat shims.
- Checked PV vs HVM/PVH branching (`paging_mode_translate(d)`) in `_get_gfn_type_access`, `put_gfn`, `get_page_from_gfn`, `mfn_to_gfn`.
- Checked cross-vCPU and cross-domain (PV64 stubdom -> HVM target) interactions:
  - PV64 stubdom calling `HVMOP_get_mem_type` on its HVM target races with `p2m_teardown()` (`X44-0108-01`).
  - Two vCPUs of the same HVM/PVH domain race `get_gfn_query_unlocked()` against `p2m_pt_set_entry()` on AMD NPT (`X44-0108-01`).
  - HVM guest `XENMEM_populate_physmap`/`XENMEM_exchange` (`extent_order=9`) overwrites stubdom-set `p2m_ioreq_server` entries (`X44-0108-02`).
  - Translated domains with `p2m_map_foreign` entries (PVH stubdom / PVH dom0, not default PV64 stubdom / PV dom0) hit `X44-0108-03` on teardown.
- Leads produced: `X44-0108-01`, `X44-0108-02`, `X44-0108-03`.

## k. XSM checks for stub domains and driver domains
- No `xsm_*` calls reside in `p2m.h`; checked caller XSM gates under Qubes default (`# CONFIG_XSM is not set`, dummy policy in `xen/include/xsm/dummy.h`):
  - `HVMOP_get_mem_type` (`hvm.c:5041`): `xsm_hvm_param(XSM_TARGET, d, ...)` permits a PV64 stubdom on its HVM target `d` without checking `d->is_dying` (`X44-0108-01`).
  - `XEN_DMOP_map_mem_type_to_ioreq_server` / `XEN_DMOP_set_mem_type` (`dm.c`): `xsm_dm_op(XSM_DM_PRIV, d)` permits a stubdom on its HVM target `d` (`X44-0108-02`).
  - `XENMEM_populate_physmap` / `XENMEM_exchange`: allowed on `DOMID_SELF` with `order <= 9` (up to `12` for driver domains with PCI passthrough, `X44-0108-02`).
  - `XENMEM_access_op` (`mem_access.c:50-56`): `XSM_DM_PRIV` passes for stubdom, but blocked by `vm_event_check_ring(d->vm_event_monitor)` under Qubes defaults.
  - `HVM_PARAM_ALTP2M` (`dummy.h:555`) and `assign_device` (`p2m_is_global_logdirty`): `XSM_PRIV` (dom0 only).
  - `XENMAPSPACE_gmfn_foreign` (`xsm_map_gmfn_foreign(XSM_TARGET, tdom, fdom)`) and `XENMEM_acquire_resource` (`xsm_domain_resource_map(XSM_DM_PRIV, d)`): only permit translated foreign maps for translated domains with `XSM_TARGET`/`XSM_DM_PRIV` over another domain (`X44-0108-03`).
- Leads produced: `X44-0108-01`, `X44-0108-02`, `X44-0108-03`.

## l. Chunk's own XSA history (`xsa-history.tsv`)
Checked all 13 XSAs touching `xen/arch/x86/include/asm/p2m.h` (plus XSA-480 on `p2m_free_ptp`):
- `XSA-27` (`b3e024f31f5b`, deferred NPT recalc): checked `p2m_recalc_type_range`/`p2m_recalc_type` and `do_recalc` — fix complete.
- `XSA-32` (`e662eca49cf7`, `get_page_from_gfn()` missing `mfn_valid()` on non-translated path): verified `mfn_valid(_mfn(gfn))` guards `get_page(page, d)` at `p2m.h:573`, and `_get_gfn_type_access()` non-translated callers validate MFN via `mfn_valid`/`get_page` — fix complete.
- `XSA-89` (`0fe53c4f279e`, preemption in `p2m_set_mem_access`): declaration only in `p2m.h`; `XENMEM_access_op` also requires `vm_event` — fix complete.
- `XSA-92` (`83bb5eb4d3`, restrict `HVMOP_set_mem_type`): checked `allow_p2m_type_change()` in `dm.c:206` and `p2m_entry_modify()` — fix complete for `set_mem_type`.
- `XSA-125` (`c3c756bde3fe`, large pages for MMIO mappings): checked `p2m_get_iommu_flags()` `mmio_ro_ranges` handling and `set_mmio_p2m_entry()` forcing 4K order on overlap (`p2m.c:1187`) — fix complete.
- `XSA-150` (`101ce5326686`, PoD eager sweep `pod.mrp` struct): struct definition only; PoD off by default — fix complete.
- `XSA-173` (`4c5d78a10dc8`, `map_domain_gfn()` signature): declaration only — fix complete.
- `XSA-222` (`a0cce6048d01`, check `guest_physmap_remove_page()` return): declaration moved — fix complete.
- `XSA-277` (`d80988cfc04e`, `put_gfn()` after `get_gfn_query()`): verified `get_gfn_query` locks and `put_gfn` unlocks — fix complete.
- `XSA-304` (`ced5685208f4`, `p2m_altp2m_get_or_propagate()` page_order): declaration only; altp2m off by default — fix complete.
- `XSA-378` (`d1bb6c97c31e`, `p2m_access_t` in `p2m_get_iommu_flags()`): checked `p2m_access_to_iommu_flags()` and `p2m_get_iommu_flags()` (`p2m.h:976-1036`) — all 11 access modes handled and fail closed to 0 — fix complete.
- `XSA-410` (`1df52a270225`, keep root pagetable in `p2m_teardown()`): **INCOMPLETE FIX** wrt `get_gfn_query_unlocked()` (`p2m.h:541-548`). XSA-410 retained the root page table while `p2m_teardown(p2m, false, ...)` runs under `p2m_lock(p2m)`, assuming concurrent readers synchronize on `p2m_lock`/`p2m_read_lock`; `get_gfn_query_unlocked()` acquires neither lock, so `p2m_teardown()` still frees L3/L2/L1 tables back to domheap via `hap_free()` while stubdom `HVMOP_get_mem_type` walks them (`X44-0108-01`). Similarly `XSA-480` (`4bc2e5333a`) synchronized hardware TLBs before freeing P2M tables in `p2m_free_ptp()`, not unlocked software walkers.
- `XSA-450` (`cc6ba68edf6d`, `p2m_get_pagetable()` `#ifdef CONFIG_HVM`): verified clean.
- Leads produced: `X44-0108-01`.
