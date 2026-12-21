# Bug-Class Checklist — X44-0092 (`xen/arch/x86/hvm/grant_table.c:1-75`, tree `r44`)

## a. Sizes, counts, and indices from a guest
- `create_grant_p2m_mapping` (`xen/arch/x86/hvm/grant_table.c:15-35`): checked `addr` (`uint64_t`), `flags` (`unsigned int`), `cache_flags` (`unsigned int`), and `addr >> PAGE_SHIFT` (line 29). On x86_64 (`CONFIG_HVM` is 64-bit only), `addr >> 12` yields a 52-bit unsigned value (`0..0x000fffffffffffff`), which fits in `gfn_t` (`unsigned long`) without truncation or signedness error. `PAGE_ORDER_4K` (0) is fixed. Low 12 bits of `addr` (`addr & ~PAGE_MASK`) are not checked and are silently dropped; `map_grant_ref` does not store `op->host_addr` in `struct grant_mapping`. `create_grant_p2m_mapping` does not bound `addr >> PAGE_SHIFT` against `domain_max_paddr_bits(d)` or IOMMU address width; `ept_set_entry` (`xen/arch/x86/mm/p2m-ept.c:824`) and `p2m_pt_set_entry` (`xen/arch/x86/mm/p2m-pt.c:622,174`) enforce 4-level (48-bit GPA) bounds, which can exceed IOMMU paging levels on <=39-bit AMD configurations (feeds into the post-write IOMMU error path in `X44-0092-01`).
- `replace_grant_p2m_mapping` (`xen/arch/x86/hvm/grant_table.c:37-65`): checked `gfn = (unsigned long)(addr >> PAGE_SHIFT)` (line 40) and `new_addr != 0` (line 45). No truncation on x86_64; out-of-range `gfn > p2m->max_mapped_pfn` returns `INVALID_MFN`/`p2m_mmio_dm` from `get_gfn_query` (`p2m-ept.c:1029`, `p2m-pt.c:794`) and fails line 49.
- Leads: `X44-0092-01` (interacts with unchecked GFN vs IOMMU width on <=39-bit AMD).

## b. Guest-controlled array indices without speculation hardening
- Checked all lines of `xen/arch/x86/hvm/grant_table.c:1-75`: neither `create_grant_p2m_mapping` nor `replace_grant_p2m_mapping` indexes any array directly.
- Checked caller array accesses in `xen/common/grant_table.c`: `map_grant_ref` uses `shared_entry_header` / `evaluate_nospec` (lines 1085, 1102, 1116), and `unmap_common` uses `block_speculation()` (line 1490) and `maptrack_entry` (which uses `array_index_nospec` on `maptrack_limit`).
- Leads: none.

## c. Guest memory double-fetch and guest handle copies
- Checked `xen/arch/x86/hvm/grant_table.c:1-75`: neither function reads or writes guest memory or takes guest handles.
- Checked callers `gnttab_map_grant_ref` (`xen/common/grant_table.c:1397-1403`), `gnttab_unmap_grant_ref` (`1714-1719`), and `gnttab_unmap_and_replace` (`1779-1784`): each copies a single `op` struct into stack storage once via `__copy_from_guest*` after `do_grant_table_op` / `compat_gnttab_op` validates `guest_handle_okay(uop, count)`.
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- `create_grant_p2m_mapping` (`hvm/grant_table.c:29-30`): calls `p2m_add_page`, which acquires and releases `p2m_lock(hostp2m(d))` (`xen/arch/x86/mm/p2m.c:651,809`). Caller `map_grant_ref` holds `rcu_read_lock` on `rd` (released at `grant_table.c:1335,1382`) and has already released `act->lock` and `grant_read_lock(rgt)` at lines 1141-1142.
- `replace_grant_p2m_mapping` (`hvm/grant_table.c:48-64`): `get_gfn_query(d, gfn, &type)` acquires `gfn_lock` (recursive `p2m_lock`), `p2m_remove_page` acquires/releases one nested level (`p2m.c:615-617`), and every return path (lines 51, 59, 63) balances `put_gfn(d, gfn)` (releasing `p2m_lock` and flushing EPT/NPT TLB via `p2m_unlock_and_tlb_flush` when `defer_flush` hits 0). Called from `unmap_common` under `rcu_read_lock(rd)` -> `grant_read_lock(rgt)` -> `act->lock`, matching Xen's `gnttab -> p2m` lock order (`xen/arch/x86/mm/mm-locks.h`, `p2m.c:2014`).
- Teardown/UAF interaction: on `create_grant_p2m_mapping` partial failure after P2M write (`p2m_altp2m_propagate_change` or post-write IOMMU error), `map_grant_ref:undo_out` drops page references and grant pins while the P2M entry remains live (and `domain_crash` on IOMMU error only issues async `vcpu_pause_nosync`). On `replace_grant_p2m_mapping` RO/RW mismatch, the writable P2M entry remains live after `PGT_writable_page` typecount is released.
- Leads: `X44-0092-01`, `X44-0092-02`.

## e. Reference counts
- Checked `create_grant_p2m_mapping` (`hvm/grant_table.c:15-35`) with `map_grant_ref` (`xen/common/grant_table.c:1145-1230,1338-1382`): `create_grant_p2m_mapping` owns no page/domain refcounts directly, but relies on the invariant that returning `GNTST_general_error` leaves no P2M grant entry installed. When `p2m_add_page` returns non-zero after installing the host P2M entry, `map_grant_ref:undo_out` skips `replace_grant_host_mapping` (`host_map_created == false`) and calls `put_page_type(pg)`, `put_page(pg)`, and `act->pin -= pin_incr`, dropping all references to `frame` while the host P2M (and possibly IOMMU) entry persists.
- Checked `replace_grant_p2m_mapping` (`hvm/grant_table.c:37-65`) with `unmap_common` / `unmap_common_complete` (`xen/common/grant_table.c:1524-1677`): because line 49 checks `!p2m_is_grant(type)` instead of matching `p2m_grant_map_ro` vs `p2m_grant_map_rw` against `flags & GNTMAP_readonly`, unmapping a writable handle against a read-only mapping of the same `frame` removes the RO P2M entry and executes `put_page_type(pg)` (`grant_table.c:1658-1660`), `act->pin -= GNTPIN_hstw_inc` (`1668`), and `reduce_status_for_pin` clearing `GTF_writing` (`943-947`) while leaving the `p2m_grant_map_rw` P2M entry intact.
- Checked `p2m_remove_page` error path at `hvm/grant_table.c:57-61`: returning `GNTST_general_error` causes `unmap_common` to abort before clearing `map->flags` or setting `op->done`, so references are retained until domain teardown (`gnttab_release_mappings`), avoiding premature release.
- Leads: `X44-0092-01`, `X44-0092-02`.

## f. Error paths leaving state half-updated
- Checked `create_grant_p2m_mapping` (`hvm/grant_table.c:29-34`): `p2m_add_page` -> `p2m_set_entry` -> `ept_set_entry` (`p2m-ept.c:956-1004`) and `p2m_pt_set_entry` (`p2m-pt.c:700-764`) write the host P2M entry before calling `iommu_iotlb_flush` / `iommu_legacy_map` / `p2m_altp2m_propagate_change`; a failure in any post-write step returns non-zero without removing the host P2M entry, and `create_grant_p2m_mapping` returns `GNTST_general_error` without rollback.
- Checked `replace_grant_p2m_mapping` (`hvm/grant_table.c:45-64`): error exits at lines 46, 55, and 60 balance `put_gfn`. If `p2m_remove_page` fails after clearing the P2M entry (post-write IOMMU/altp2m failure), the maptrack handle stays active until domain teardown (`gnttab_release_mappings`) and subsequent unmap calls on that GFN fail line 49 (`!p2m_is_grant`), leaking the handle only for the caller's own domain lifetime.
- Leads: `X44-0092-01`.

## g. Hypercall continuations and preemption
- Checked `xen/arch/x86/hvm/grant_table.c:1-75`: both functions operate on a single 4K page (`PAGE_ORDER_4K`), with no loops and O(1) page-table walk work (4 levels max).
- Checked callers: `gnttab_map_grant_ref` (`grant_table.c:1394`) checks `hypercall_preempt_check()` per entry; `gnttab_unmap_grant_ref` (`1731`) and `gnttab_unmap_and_replace` (`1796`) check per batch of `GNTTAB_UNMAP_BATCH_SIZE` (32).
- Leads: none.

## h. ASSERT-only checks, BUG/BUG_ON, domain_crash, panic paths
- Checked `xen/arch/x86/hvm/grant_table.c:1-75`: contains no `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Checked callees: `p2m_add_page` (`p2m.c:687-698`) calls `domain_crash(d)` (crashes only calling domain `d`) if `gfn` already holds a `p2m_is_special` entry (grant, foreign, direct MMIO), and `ASSERT_UNREACHABLE()` at lines 637 and 647 are guarded by `paging_mode_external` (`arch/x86/include/asm/grant_table.h:21`) and RAM page validation (`grant_table.c:1166`). `iommu_map`/`iommu_iotlb_flush` call `domain_crash(d)` for non-hardware domains on error, which uses async `vcpu_pause_nosync` (part of `X44-0092-01`). `p2m_remove_page` has `ASSERT(gfn_locked_by_me)` satisfied by `get_gfn_query`.
- Leads: `X44-0092-01` (async `domain_crash` on IOMMU failure after P2M write).

## i. Uninitialised data copied to a guest
- Checked `xen/arch/x86/hvm/grant_table.c:1-75`: neither function copies structs to a guest; both return integer `GNTST_*` status codes (`GNTST_okay` or `GNTST_general_error`).
- Checked `map_grant_ref` (`grant_table.c:1331-1333,1380`) and `unmap_grant_ref` (`1695`): `op` was copied from the guest and only `status` (plus `handle` and `dev_bus_addr` on map success) is updated before copying back.
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Checked `xen/common/compat/grant_table.c:21-31`: `CHECK_gnttab_map_grant_ref`, `CHECK_gnttab_unmap_grant_ref`, and `CHECK_gnttab_unmap_and_replace` verify identical 32-bit and 64-bit ABI layouts, so 32-bit HVM guests invoke the same `gnttab_*` handlers directly (`CONFIG_COMPAT=y`, `CONFIG_PV32` disabled in `xen/.config`).
- Checked PV vs HVM/PVH difference: `replace_grant_pv_mapping` (`xen/arch/x86/pv/grant_table.c:279-281`) validates `(_PAGE_PRESENT | _PAGE_RW)` against `grant_pte_flags`, whereas `replace_grant_p2m_mapping` (`hvm/grant_table.c:49`) omits the RO vs RW check (`X44-0092-02`). Also, for PV domains, `gnttab_need_iommu_mapping(ld)` handles IOMMU in `map_grant_ref` with `host_map_created == true` rollback via `replace_grant_host_mapping`, whereas for HVM/PVH domains (`paging_mode_translate(ld) == true`), IOMMU updates occur inside `p2m_add_page` -> `ept_set_entry` / `p2m_pt_set_entry` before `host_map_created` is set (`X44-0092-01`).
- Checked other vCPUs: concurrent `create_grant_p2m_mapping` / `replace_grant_p2m_mapping` calls serialize on `p2m_lock(hostp2m(d))`. On post-write IOMMU error in `create_grant_p2m_mapping`, `domain_crash(d)` uses `vcpu_pause_nosync(v)`, leaving sibling vCPUs running briefly after `map_grant_ref:undo_out` releases `pg` (`X44-0092-01`).
- Leads: `X44-0092-01`, `X44-0092-02`.

## k. XSM checks
- Checked `xen/arch/x86/hvm/grant_table.c:1-75` and callers: `map_grant_ref` calls `xsm_grant_mapref(XSM_HOOK, ld, rd, op->flags)` (`grant_table.c:1053`); `unmap_common` calls `xsm_grant_unmapref(XSM_HOOK, ld, rd)` (`grant_table.c:1454`). Under Qubes defaults (`CONFIG_XSM` is not set in `xen/.config`), `xen/include/xsm/dummy.h:82-83,194-206` permits `XSM_HOOK` between any two domains, allowing an HVM qube and its PV64 stubdomain to map each other's grants (relevant precondition for `X44-0092-02`). No missing `xsm_*` hook in this chunk.
- Leads: none (XSM dummy policy is an enabling precondition for `X44-0092-02`, not a missing XSM check).

## l. Chunk XSA history (`XSA-234`, `XSA-543`)
- Checked `xsa-history.tsv`: lists `XSA-234` and `XSA-543` for `xen/arch/x86/hvm/grant_table.c`.
- `XSA-234` (`16b1414de91b`) fixed RO/RW permission checking on grant unmap for PV (`replace_grant_pv_mapping`), missing HVM (`replace_grant_p2m_mapping`).
- `XSA-543` (`CVE-2026-142564`, 3 Dec 2026) added the missing `type != exp_type` check to `replace_grant_p2m_mapping` (`0510-xsa543.patch` in `r43` / `qubes-vmm-xen release4.3` `4.19.6-7+`).
- Checked `r44` (`qubes-vmm-xen main`, `4.22.0-1`, `9b0525df4bcc`): `0510-xsa543.patch` is **absent** from `r44` (and from `QubesOS/xen dev-qubes`), leaving `replace_grant_p2m_mapping` at `hvm/grant_table.c:49` directly vulnerable to `XSA-543`.
- Leads: `X44-0092-02`.
