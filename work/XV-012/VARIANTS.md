# XV-012: similar code for the leads of XF44-0105 to XF44-0114

No lead was refuted, so all 16 got a variant search: one `xenidx.py similar` on the lead's function and two `xenidx.py query --tree r44 ... -k 10` runs describing the code pattern, 48 runs in all. The raw output is in `xenidx-runs.txt` in this lane dir. I also grepped r44 for the exact constructs behind each lead: `__pa(HYPERVISOR_VIRT_END - 1)` and `virt_to_mfn(HYPERVISOR_VIRT_END - 1)`, every `get_gfn_query_unlocked()` caller, `PGT_non_coherent`, the `rc == -EINTR && i` conversions in `promote_l*`/`demote_l*`, every `|= PGT_validated`, `d->vcpu[` indexing after a `max_vcpus` check, `dom_io` handling in `xen/include/xsm/dummy.h`, and `page_list_del(..., &d->page_list)`.

The searches found twelve locations with the same pattern outside the lead lines. Each has its own verdict below. Other top hits were read and cleared; they are listed at the end.

---

## LEAD V-012-01 | xen/arch/x86/setup.c:1775 | boot-time directmap limit, kexec mapping (:1815) and xenheap limit (:1908) use the same `__pa(HYPERVISOR_VIRT_END - 1)` cutoff as X44-0106-01

VERDICT V-012-01: code-note

Found by grep of `HYPERVISOR_VIRT_END - 1`. `setup.c:1775` decides which part of each RAM range is mapped with `_PAGE_GLOBAL` and handed to the boot allocator. `:1815` clips the kexec crash area mapping, and `:1908` sets the xenheap limit through `virt_to_mfn(HYPERVISOR_VIRT_END - 1)`. Under PDX offset compression these values over- or undershoot exactly as in X44-0106-01. An overshoot lets xenheap pages land outside the directmap range that PV L4s map. Only the firmware memory map decides this, at boot. Same code in dev-qubes. r43 (mask compression) is not affected.

## LEAD V-012-02 | xen/arch/x86/include/asm/mm.h:660 | `arch_mfns_in_directmap()` derives the PV-visible directmap end with `virt_to_mfn(eva - 1) + 1`

VERDICT V-012-02: code-note

The top hit of both X44-0106-01 queries. `init_node_heap()` (`common/page_alloc.c:619,628`) uses it to decide whether per-node heap metadata may sit in the directmap. Same cutoff problem, reached only at boot and from dom0's `XENPF_mem_hotadd`. XF44-0107 marked this row `unreachable` for that reason, which I agree with on reach.

## LEAD V-012-03 | xen/arch/x86/x86_64/mm.c:1231 | memory hot-add splits new RAM at `virt_to_mfn(HYPERVISOR_VIRT_END - 1) + 1`

VERDICT V-012-03: code-note

Found by grep. `memory_add()` maps the part below this value with `_PAGE_GLOBAL` into the directmap. Same cutoff problem, reachable only through dom0's `XENPF_mem_hotadd`.

## LEAD V-012-04 | xen/arch/x86/mm/p2m-pt.c:873 | `p2m_pt_get_entry()` reads the live L2 entry for flags (:873) and again for the MFN (:900, :901), likewise the L3 entry (:831, :861), without `read_atomic()`

VERDICT V-012-04: code-note

Found by `query "lockless walk of p2m page table reading the same entry twice"` (rank 3), and part of the finder's text for X44-0108-01. On AMD, lockless callers (`get_gfn_query_unlocked()`) can combine the flags of an old table pointer with the MFN of a new 2 MiB entry if the compiler emits two loads. The EPT walker reads each entry once (`p2m-ept.c:331-334`). As shown under X44-0108-01, the lockless callers use the result only as a type hint for the calling domain's own emulation, so the effect stays in that domain. A `read_atomic()` copy as in EPT would close it. Same code in dev-qubes and r43.

## LEAD V-012-05 | xen/arch/x86/mm/p2m-pod.c:773 | PoD zero-check accepts `p2m_ioreq_server` as RAM and replaces the L1 with a PoD superpage, leaving `ioreq.entry_count` high

VERDICT V-012-05: duplicate X44-0122-01 (XF44-0122, tracker work/XF44-0122/FINDINGS.md)

Found by `query "superpage entry replaces a page table without per-entry accounting of the freed entries"` (rank 2). It is the same counter gap as X44-0108-02, reached through `p2m_pod_zero_check_superpage()` instead of `p2m_add_page()`.

## LEAD V-012-06 | xen/arch/x86/mm.c:1904 | `demote_l2_table()` has the same `i < L2_PAGETABLE_ENTRIES - 1` test as X44-0112-01

VERDICT V-012-06: refuted

Found by `similar demote_l4_table` (rank 2). The X44-0112-01 problem needs an L2 that is partial at slot 511 with `PTF_partial_set`, that is, a partial child at slot 511. An L2's children are L1 tables. `promote_l1_table()` is not preemptible and `demote_l1_table()` cannot stop partway, so L1 tables are never partial. Without `CONFIG_PV_LINEAR_PT` (off in this build) no L2 entry points to an L2. The case cannot arise.

## LEAD V-012-07 | xen/arch/x86/domain.c:2380 | `relinquish_memory()` sets `PGT_validated` after `devalidate_page()` returns `-EINTR`, also for pages that came in partial

VERDICT V-012-07: refuted

Found while checking `_put_final_page_type()` callers. The pattern matches X44-0112-01, but the `-EINTR` at the first entry needs another CPU changing a child's `type_info` at the same time. During `relinquish_memory()` the domain is dying with all vCPUs paused (`domain_kill()`), and no other untrusted domain can take type references on its page tables. The finder of X44-0112-01 came to the same conclusion.

## LEAD V-012-08 | xen/arch/x86/mm.c:1469 | `promote_l2_table()` records `partial_flags` only `if ( i )`, as in X44-0112-02

VERDICT V-012-08: refuted

Found by `similar promote_l3_table` (rank 4). The slot-0 leak needs a partial child at slot 0. As in V-012-06, an L2's children are L1 tables, which are never partial without linear page tables (`CONFIG_PV_LINEAR_PT` off). `get_l2_linear_pagetable()` is the stub that returns 0 (`mm.c:741-748,1116`).

## LEAD V-012-09 | xen/arch/x86/mm.c:3112 | `_get_page_type()` clears `PGT_non_coherent` with a plain read-modify-write

VERDICT V-012-09: refuted

Found while checking the non-atomic `type_info` writes for X44-0111-01. This runs only when the new type is not `PGT_writable_page`. For HVM pages the only such type is `PGT_shared_page` (mem-sharing off). For PV pages, a writable WC mapping by any domain first takes a writable type reference (`get_page_from_l1e()` `:1002-1007`), which cannot coexist with a page-table type being validated, so no concurrent `set_bit` is possible. Only the `:3122` write of X44-0111-01 is exposed.

## LEAD V-012-10 | xen/arch/x86/pv/ro-page-fault.c:212 | `ptwr_emulated_update()` drops the old PTE's references with `put_page_from_l1e()` and no TLB flush of the writing domain

VERDICT V-012-10: duplicate X44-0094-01 (XF44-0094 noted this site as a variant; same root cause as X44-0112-04)

Found by grep of `put_page_from_l1e(` callers. It is the same missing flush as X44-0112-04, through the emulated page-table write path. One lab test can cover all three paths.

## LEAD V-012-11 | xen/arch/x86/hvm/dm.c:307 | `inject_event()` checks `data->vcpuid` against `max_vcpus` and then indexes `d->vcpu[]` with no speculation barrier

VERDICT V-012-11: duplicate V-003-05 (XV-003 VARIANTS.md)

Found by grep of `d->vcpu[` after a `max_vcpus` check. The stub domain supplies the 32-bit index through `XEN_DMOP_inject_event`. It is the same hardening gap as X44-0113-03, with a larger out-of-range offset.

## LEAD V-012-12 | xen/arch/x86/cpu/vpmu.c:572 | `pvpmu_init()` (and `pvpmu_finish()`, :620) index `d->vcpu[params->vcpu]` after a bare bounds check

VERDICT V-012-12: refuted

Found by grep. Same pattern as X44-0113-03, but `do_xenpmu_op()` returns `-EOPNOTSUPP` unless vPMU was enabled on the Xen command line (`vpmu.c:35` default 0, `:649`). Qubes does not set the `vpmu` option, so no domain reaches these lines.

---

## Top hits read and cleared (not variants)

| Lead | Hit | Why it is not the same defect |
|---|---|---|
| X44-0106-01 | `domain_page_map_to_mfn`, `virt_to_maddr`, `maddr_to_virt`, `xen_map_to_mfn`, `dbg_pv_va2mfn` | They translate addresses that are known to be mapped. None derives a range limit from an address that may be unbacked. |
| X44-0108-01 | `p2m_get_page_from_gfn`, `get_gfn_type_access`, `p2m_find_entry`, `nestedhap_walk_L0_p2m` | They take the P2M lock, or nested HVM is off in Qubes. |
| X44-0108-02 | `ept_split_super_page`, `p2m_next_level` | A split creates entries of the old superpage type. A superpage can never be `p2m_ioreq_server` (`BUG_ON` in `p2m_entry_modify()`). |
| X44-0108-03 | `p2m_remove_page`, `p2m_remove_entry`, `p2m_add_foreign`, `clear_identity_p2m_entry` | `XENMEM_remove_from_physmap` holds an extra reference. `p2m_add_foreign()` replacing an old foreign entry fails earlier in `guest_remove_page()`. The identity and MMIO paths do not touch foreign entries. |
| X44-0109-01 | `__domain_crash`, `pv_map_ldt_shadow_page` | They do not return a value that makes a foreign caller restart. |
| X44-0111-01 | `put_page_from_l1e`, `validate_page`, `_put_final_page_type` | Their non-atomic `type_info` writes run on PV page-table pages, which cannot receive the foreign `set_bit` (see V-012-09). |
| X44-0112-03 | `dec_linear_uses`, `dec_linear_entries` | Guarded by `type & PGT_validated` in `_put_final_page_type()`. |
| X44-0113-01 | `cleanup_page_mappings`, `get_page_and_type_from_mfn` | `cleanup_page_mappings()` leaves `type_info` alone when the IOMMU unmap fails. |
| X44-0113-02 | `vcpu_destroy_pagetables`, `new_guest_cr3`, `MMUEXT_UNPIN_TABLE`, `MMUEXT_NEW_USER_BASEPTR` | They start from a full type reference, where `(rc == -ERESTART)` is right. `arch_set_info_guest()` is X44-0003-01 (XV-001B). |
| X44-0113-03 | `domain_vcpu`, `vpmask_set`, `hv_vpset_to_vpmask`, `xenctl_bitmap_to_cpumask` | They use `array_index_nospec()` or fixed-size bitmaps. |
| X44-0113-04 | `do_mmuext_op`, `__do_update_va_mapping`, `xsm_update_va_mapping` | Their XSM hooks do not exempt `dom_io`, so an unprivileged caller gets `-EPERM`. |
| X44-0114-01 | `free_domheap_pages`, `free_domstatic_page`, `p2m_pod_cache_add` | They unlink with `page_list_del2()`/`arch_free_heap_page()`, or run under the PoD lock before relinquish. |
| X44-0114-02 | `dbg_hvm_va2mfn`, `map_domain_gfn` | They call `put_gfn()` on every exit. |
