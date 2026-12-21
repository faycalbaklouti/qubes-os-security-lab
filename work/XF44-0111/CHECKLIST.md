# Bug-Class Checklist — X44-0111 (`xen/arch/x86/mm.c:1-1404`, tree `r44`)

- **a. Sizes, counts, and indices (overflow, truncation, signedness, off-by-one, upper bounds)**
  - Checked `init_frametable_chunk` (`:198-224`), `init_frametable` (`:226-250`), `arch_init_memory` (`:277-380`): boot-only `__init` code operating on host PDX/e820 bounds.
  - Checked `page_is_ram_type` (`:382-420`) and `page_get_ram_type` (`:427-468`): `maddr + PAGE_SIZE` would wrap for `mfn >= (1ULL << 52) - 1`, but all callers pass host/e820/PCI MFNs rather than guest values (`subpage_mmio_map_page` passes Xen-registered `entry->mfn`).
  - Checked `domain_get_maximum_gpfn` (`:470-479`): PV path avoids underflow on `0` via `(arch_get_max_pfn(d) ?: 1) - 1`.
  - Checked `make_cr3` (`:514-521`): `mfn_x(mfn) << PAGE_SHIFT` operates on pre-validated root pagetable MFNs (`< max_page`).
  - Checked `is_memory_hole` (`:777-797`): checks `!entry->size` before `entry->addr + entry->size - 1`; callers pass `start <= end` from MCFG/BAR ranges.
  - Checked `get_page_from_l1e` (`:847-1039`): `pte_flags_to_cacheattr(l1f)` yields `0..7` (shift `0..56` on 64-bit `XEN_MSR_PAT`); `mfn` is validated by `mfn_valid()` before frametable dereference.
  - Checked `put_data_pages` (`:1265-1277`) and `promote_l1_table` (`:1317-1366`): `promote_l1_table` loop bounds `0..L1_PAGETABLE_ENTRIES-1` (512) and rollback `while (i-- > 0)` handle `i == 0` without underflow.
  - Leads: none.

- **b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`**
  - Checked every array/table indexing site in `:1-1404`: `e820.map[i]` (`:306`, `:389`, `:435`, `:785`), `pl1e[i]` (`:1328-1362`), `pl3e[3]` (`:1382`), and frametable indexing `mfn_to_page(_mfn(mfn))` (`:770`, `:851`, `:1059`, `:1199`).
  - Verified `__mfn_valid()` (`xen/common/pdx.c:52`) applies `evaluate_nospec(invalid)` before `pdx_group_valid` lookup and before callers dereference `mfn_to_page(mfn)`.
  - Leads: none.

- **c. Double fetch and guest memory copy handles**
  - Checked all functions in `:1-1404` for `copy_from_guest`, `copy_to_guest`, `__copy_*`, and `guest_handle_okay`: none are present in this range.
  - Checked `promote_l1_table` (`:1328-1351`), which reads `pl1e[i]` multiple times: the candidate L1 page is validate-locked (`type_count == 1`, `!PGT_validated`), TLB-flushed, and IOMMU-unmapped before `promote_l1_table` runs, preventing concurrent guest CPU or DMA modification.
  - Leads: none.

- **d. Locking, lock order, RCU, teardown races, and use-after-free**
  - Checked `share_xen_page_with_guest` (`:481-512`): takes `nrspin_lock(&d->page_alloc_lock)`, uses `smp_wmb()` before `count_info` update, and gates `xenpage_list`/`PGC_allocated` on `!d->is_dying`; callers in `grant_table.c` serialize under `grant_write_lock`.
  - Checked `write_ptbase` (`:523-549`): orders XPTI/non-XPTI per-CPU `pv_cr3`/`use_pv_cr3`/`xen_cr3` updates around serializing `switch_cr3_cr4()`.
  - Checked `get_page_from_l1e` (`:1002-1027`): for foreign writable WC mappings of `paging_mode_external` (HVM/PVH) pages, `write` is `false` so no type reference is acquired, yet `set_bit(_PGT_non_coherent, &page->u.inuse.type_info)` runs at `:1027` concurrently with non-atomic `page->u.inuse.type_info |= PGT_validated;` in `_get_page_type` (`:3122`), allowing `_PGT_non_coherent` to be lost.
  - Leads: `X44-0111-01`.

- **e. Reference counts (general refs, type refs, domain refs, error paths)**
  - Checked `share_xen_page_with_guest` (`:481-512`): acquires `get_knownalive_domain(d)` on first xenheap page and avoids taking `PGC_allocated | 1` when `d->is_dying`.
  - Checked `get_page_from_l1e` (`:847-1039`) across every exit: `!valid` takes no ref; `dom_io` drops ref immediately at `:879`; `could_not_pin` calls `put_page` iff `real_pg_owner != NULL` at `:1036-1037`; `is_special_page` failure drops `write` type ref and general ref at `:1012-1014`.
  - Checked `get_page_and_type_from_mfn` (`:1055-1114`): matches general ref retention across success, `PTF_partial_set`, `old_guest_table`, and `PTF_retain_ref_on_restart` restart paths.
  - Checked `put_page_from_l1e` (`:1190-1240`) against `get_page_from_l1e` (`:1002-1003`) and `gnttab_host_mapping_get_page_type` (`xen/arch/x86/include/asm/grant_table.h:60-61`): type-ref drop conditions match.
  - Checked `put_pt_page` (`:1243-1263`) and `promote_l1_table` (`:1360-1365`): balanced release on normal, deferred, preempted, and rollback paths.
  - Leads: none.

- **f. Error paths leaving state half-updated**
  - Checked `get_page_from_l1e` (`:847-1039`): `set_bit(_PGT_non_coherent)` at `:1027` runs after all validation checks pass.
  - Checked `promote_l1_table` (`:1317-1366`): in-place `l1e_flip_flags` / `adjust_guest_l1e` edits on slots `0..i-1` before a failure at slot `i` leave no dangling refs because `while (i-- > 0) put_page_from_l1e(pl1e[i], d)` unwinds all prior refs and the page stays unvalidated.
  - Leads: none.

- **g. Hypercall continuations and preemption**
  - Checked `get_page_from_l2e` (`:1118-1138`), `get_page_from_l3e` (`:1142-1162`), `get_page_from_l4e` (`:1166-1184`): L3/L4 pass `PTF_preemptible`; L2 asserts `!PTF_preemptible` because `promote_l1_table` is bounded to 512 entries.
  - Checked `put_pt_page` (`:1243-1263`): supports `PTF_defer` (via `old_guest_table`) and passes `PTF_preemptible` to `_put_page_type`.
  - Checked `put_data_pages` (`:1265-1277`): non-preemptible loop up to 262,144 pages for L3 `_PAGE_PSE`, unreachable from guests because `_PAGE_PSE` is forbidden by `L2_DISALLOW_MASK` and `l3_disallow_mask`.
  - Leads: none.

- **h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`**
  - Checked `BUG_ON(pvh_boot && trampoline_phys != 0x1000)` (`:293`): boot-only `__init`.
  - Checked `ASSERT_UNREACHABLE()` at `:859` (all callers check `_PAGE_PRESENT`) and `:925` (`parse_mmio_relax` constrains `opt_mmio_relax` to `{-1, 0, 1}`).
  - Checked all `ASSERT()` calls (`:205`, `:351`, `:484`, `:500`, `:752`, `:757`, `:771`, `:1109`, `:1131`, `:1250`, `:1269`, `:1345`): guard internal Xen caller invariants rather than guest inputs.
  - Checked `BUG_ON` calls in `pae_xen_mappings_check` (`:1394`, `:1395`, `:1398`): unreachable because `CONFIG_PV32` is disabled.
  - Leads: none.

- **i. Uninitialized data copied to a guest**
  - Checked all functions in `:1-1404`: none copy structures or partial buffers to guest memory (`domain_get_maximum_gpfn` returns an `unsigned long`).
  - Leads: none.

- **j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPU state**
  - Checked `CONFIG_PV32` paths (`l3_disallow_mask`, `get_page_from_l3e:1157`, `pae_xen_mappings_check:1375-1404`): `CONFIG_PV32` is off in Qubes `r44`.
  - Checked PV vs external-paging (HVM/PVH) boundary in `get_page_from_l1e` (`:1002-1027`): foreign PV64 mappings of `paging_mode_external` pages skip `get_page_type()` while still writing `type_info` via `set_bit(_PGT_non_coherent)`.
  - Checked `make_cr3` (`:514-521`), `write_ptbase` (`:523-549`), and `update_cr3` (`:559-574`) for cross-vCPU and XPTI/PCID state consistency.
  - Leads: `X44-0111-01`.

- **k. XSM checks (stub domain / driver domain privilege)**
  - Checked `get_page_from_l1e` MMIO checks (`:881-909`): `DOMID_IO` reverts `pg_owner` to `curr->domain`, and `iomem_access_permitted()` is enforced on both `pg_owner` and `l1e_owner`.
  - Checked `get_page_from_l1e` transitive foreign mapping check (`:968-987`): requires `pg_owner != l1e_owner` and `xsm_priv_mapping(XSM_TARGET, pg_owner, real_pg_owner)`, preventing a stubdom (`l1e_owner`) targeting its HVM (`pg_owner`) from mapping any third domain.
  - Leads: none.

- **l. Chunk XSA history (re-checking fixed sites and same-class bugs)**
  - `xsa-history.tsv` lists `-` for `xen/arch/x86/mm.c`, while upstream git log shows XSA fixes in this range including XSA-402 (`c1c9cae3a9`/`ae09597da3` at `get_page_from_l1e:1025-1027`), XSA-299 (`get_page_and_type_from_mfn` / `put_pt_page`), XSA-273 (`pv_l1tf_check_l1e` in `promote_l1_table:1330`), and XSA-240/280/282 (`is_iomem_page`, linear PT disabled via `!CONFIG_PV_LINEAR_PT`, MMIO/PAT handling under Qubes patch 1018).
  - Re-checking the XSA-402 fix site at `get_page_from_l1e:1025-1027` against `_get_page_type:3122` uncovered an incomplete fix for foreign WC mappings of `paging_mode_external` pages.
  - Leads: `X44-0111-01`.
