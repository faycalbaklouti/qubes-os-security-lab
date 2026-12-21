# Bug-Class Checklist — X43-0032 (`xen/arch/x86/hvm/grant_table.c:1-76`, tree `r43`)

Chunk scope: `create_grant_p2m_mapping` (15-35) and `replace_grant_p2m_mapping` (37-66) in `/srv/lanes/xenwave/trees/r43/xen/arch/x86/hvm/grant_table.c`.

## a. Sizes, counts, and indices from a guest
- Checked `create_grant_p2m_mapping` (`xen/arch/x86/hvm/grant_table.c:15-35`): `addr` (`uint64_t`) is shifted right by `PAGE_SHIFT` (12) at line 29 to form `_gfn(addr >> PAGE_SHIFT)` (`0..0x000fffffffffffff`), which fits in `gfn_t` (`unsigned long` on 64-bit x86) without truncation, sign error, or colliding with `INVALID_GFN` (`~0UL`). Order is constant `PAGE_ORDER_4K` (`0`). Low 12 bits (`addr & ~PAGE_MASK`) are ignored; `map_grant_ref` does not store `op->host_addr` in maptrack, and `unmap_common` treats `op->host_addr == 0` as a no-op without releasing refs. `create_grant_p2m_mapping` does not bound `gfn` against `domain_max_paddr_bits(d)` or IOMMU table depth; `ept_set_entry` (`xen/arch/x86/mm/p2m-ept.c:821`) and `p2m_pt_set_entry` (`xen/arch/x86/mm/p2m-pt.c:597`) enforce a 36-bit GFN bound, whereas `amd_iommu_map_page` (`xen/drivers/passthrough/amd/iommu_map.c:304,451`) enforces `9 * hd->arch.amd.paging_mode` bits (27 bits when `domain_max_paddr_bits(d) <= 39`).
- Checked `replace_grant_p2m_mapping` (`xen/arch/x86/hvm/grant_table.c:37-66`): `gfn = (unsigned long)(addr >> PAGE_SHIFT)` at line 40 has no 64-bit truncation; `gfn > p2m->max_mapped_pfn` returns `INVALID_MFN` and `p2m_mmio_dm` from `ept_get_entry`/`p2m_pt_get_entry` and is rejected at line 50.
- Leads: `X43-0032-01` (interacts with unchecked GFN vs AMD IOMMU paging mode width).

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked `xen/arch/x86/hvm/grant_table.c:1-76`: neither function indexes an array with guest-controlled data. `addr >> PAGE_SHIFT` is passed to P2M walk helpers (`p2m_add_page`, `get_gfn_query`, `p2m_remove_page`) which bound indices at page-table walk boundaries (`ept_set_entry:821`, `p2m_pt_set_entry:597`, `p2m_find_entry:175`).
- Leads: none.

## c. Guest memory double fetch / unchecked handles
- Checked `xen/arch/x86/hvm/grant_table.c:1-76` and callers: neither function accesses guest memory directly. Callers validate guest handles with `guest_handle_okay` (`xen/common/grant_table.c:3723,3739,3755`) and copy each op once by value via `__copy_from_guest_offset` / `__copy_from_guest` (`xen/common/grant_table.c:1395,1712,1777`).
- Leads: none.

## d. Locking, RCU, teardown races, and use-after-free
- Checked `create_grant_p2m_mapping` (`hvm/grant_table.c:15-35`): called from `map_grant_ref` (`common/grant_table.c:1222`) with `rcu_lock_domain_by_id(op->dom)` held and grant locks already released (`1139-1140`). `p2m_add_page` (`xen/arch/x86/mm/p2m.c:633,791`) acquires and releases the host `p2m_lock(p2m)` write lock around the lookup and update.
- Checked `replace_grant_p2m_mapping` (`hvm/grant_table.c:37-66`): called from `unmap_common` (`common/grant_table.c:1524`) under `rcu_lock_domain_by_id(dom)`, `grant_read_lock(rgt)`, and `active_entry_acquire(rgt, ref)`. Line 49 acquires the host P2M write lock (`get_gfn_query` -> `gfn_lock` -> `p2m_lock`), holds it across the type/MFN validation (line 50) and recursive `p2m_remove_page` (line 58), and releases it via `put_gfn` on every exit path (lines 52, 60, 64), triggering synchronous EPT/NPT TLB flush (`p2m_unlock_and_tlb_flush`, `p2m.c:269-278`; `hap_write_p2m_entry_post`, `hap.c:804-810`). Checked all `grant_read_lock`, `grant_write_lock`, and `active_entry_acquire` sites in `r43`: lock order `grant_lock -> p2m_lock` matches `xenmem_add_to_physmap_one` (`p2m.c:2009,2059`), and no path acquires a grant lock under `p2m_lock`.
- Checked teardown/UAF: on partial `p2m_add_page` failure after the host P2M entry is written, `create_grant_p2m_mapping` returns `GNTST_general_error` without removing the P2M entry, and `map_grant_ref:undo_out` drops page/type references while the P2M mapping remains live.
- Leads: `X43-0032-01`.

## e. Reference counts (page, domain, RCU, grant pins)
- Checked `create_grant_p2m_mapping` (`hvm/grant_table.c:15-35`) and `map_grant_ref` (`common/grant_table.c:1143-1227,1336-1380`): `map_grant_ref` holds `refcnt` (and `typecnt` when `gnttab_host_mapping_get_page_type` is true) and `act->pin` across `create_grant_p2m_mapping`. If `create_grant_p2m_mapping` returns `GNTST_general_error`, `host_map_created` stays `false`, so `undo_out` skips `replace_grant_host_mapping` and releases `typecnt`, `refcnt`, and `act->pin`. When `p2m_add_page` fails after writing the host P2M entry (`ept_set_entry:975,981,996` or `p2m_pt_set_entry:751`), this drops all references while the foreign frame remains mapped in the host P2M.
- Checked `replace_grant_p2m_mapping` (`hvm/grant_table.c:37-66`) and `unmap_common` / `unmap_common_complete` (`common/grant_table.c:1522-1531,1652-1675`): `replace_grant_p2m_mapping` removes the matching grant P2M entry and flushes TLB/IOTLB before returning `GNTST_okay`; on any error it returns `GNTST_general_error` so `unmap_common` retains `GNTMAP_host_map`, page/type refs, and `act->pin`. Checked self-grant interaction with `guest_remove_page` (`common/memory.c:315-456`): `put_page_alloc_ref` drops only `PGC_allocated` once while the maptrack ref stays held until teardown.
- Leads: `X43-0032-01`.

## f. Error paths leaving state half-updated
- Checked `create_grant_p2m_mapping` (`hvm/grant_table.c:22-34`): line 22 returns before any state change. Lines 29-32 treat every non-zero return from `p2m_add_page` as if no mapping were installed, even though `ept_set_entry` (`p2m-ept.c:953,971-983,994-999`) and `p2m_pt_set_entry` (`p2m-pt.c:701,748-753`) leave the written `p2m_grant_map_rw/ro` entry in place on post-write IOMMU or altp2m propagation failures, and `p2m_add_page` (`p2m.c:753-780`) does not roll back grant entries.
- Checked `replace_grant_p2m_mapping` (`hvm/grant_table.c:46-65`): all three error paths (lines 47, 56, 61) release `p2m_lock` when held (`put_gfn` at lines 52 and 60) and return `GNTST_general_error` so `unmap_common` does not clear `GNTMAP_host_map` or release references.
- Leads: `X43-0032-01`.

## g. Hypercall continuations and preemption
- Checked `xen/arch/x86/hvm/grant_table.c:1-76` and callers: both functions operate on a single 4K page (`PAGE_ORDER_4K`), with O(1) work and no loops. Batch preemption is handled in `gnttab_map_grant_ref` (`common/grant_table.c:1392`), `gnttab_unmap_grant_ref` (`1729`), and `gnttab_unmap_and_replace` (`1794`).
- Leads: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, and `panic()` paths
- Checked `xen/arch/x86/hvm/grant_table.c:1-76`: neither function contains `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Checked callees: `p2m_add_page` (`p2m.c:619,629`) `ASSERT_UNREACHABLE` checks are satisfied because `create_grant_host_mapping` guards on `paging_mode_external(current->domain)` (which implies `paging_mode_translate`) and `map_grant_ref` rejects `!pg` / `dom_io` for external paging (`grant_table.c:1164`). `p2m_add_page` (`p2m.c:678`) calls `domain_crash(current->domain)` if the target GFN already holds a `p2m_is_special` entry (self-crash of the calling domain only). `iommu_map` (`iommu.c:370`), `iommu_iotlb_flush` (`iommu.c:503`), and `amd_iommu_map_page` (`amd/iommu_map.c:457`) call `domain_crash(d)` (via async `vcpu_pause_nosync`, `common/domain.c:1114`) on post-write IOMMU error. `p2m_remove_page` (`p2m.c:531,593`) assertions are satisfied by `paging_mode_external` and `get_gfn_query`.
- Leads: `X43-0032-01` (async `domain_crash` on post-write IOMMU failure).

## i. Uninitialised data copied to a guest
- Checked `xen/arch/x86/hvm/grant_table.c:1-76`: neither function copies structs to guest memory or fills out-parameters; both return only `GNTST_okay` (`0`) or `GNTST_general_error` (`-1`).
- Leads: none.

## j. 32-bit compat translation; PV vs HVM vs PVH differences; other vCPUs
- Checked 32-bit compat: `xen/common/compat/grant_table.c:22,26,30` verify via `CHECK_gnttab_*` that `gnttab_map_grant_ref`, `gnttab_unmap_grant_ref`, and `gnttab_unmap_and_replace` have identical 32-bit and 64-bit layouts (`host_addr` and `new_addr` are `uint64_t`).
- Checked PV vs HVM/PVH differences: `asm/grant_table.h:21-23,30-32` dispatch `paging_mode_external(current->domain)` (HVM and PVH domains, including HVM driver domains `sys-net` and `sys-usb`) to this file, whereas PV64 stub domains dispatch to `xen/arch/x86/pv/grant_table.c`. For PV domains (`!paging_mode_translate`), IOMMU mapping happens in `map_grant_ref` (`grant_table.c:1246-1315`) after `host_map_created = true` so failure rolls back via `replace_grant_host_mapping`; for HVM/PVH domains (`paging_mode_translate`), IOMMU mapping happens inside `p2m_add_page` -> `p2m_set_entry` before `host_map_created` is set (`X43-0032-01`).
- Checked other vCPUs: concurrent maps/unmaps serialize on `p2m_lock`; `replace_grant_p2m_mapping` flushes EPT/NPT TLBs synchronously before returning. On post-write IOMMU error in `create_grant_p2m_mapping`, `domain_crash(d)` uses `vcpu_pause_nosync(v)`, leaving sibling vCPUs briefly able to execute after `map_grant_ref:undo_out` drops page references (`X43-0032-01`).
- Leads: `X43-0032-01`.

## k. XSM checks
- Checked `xen/arch/x86/hvm/grant_table.c:1-76` and callers: `map_grant_ref` calls `xsm_grant_mapref(XSM_HOOK, ld, rd, op->flags)` (`common/grant_table.c:1051`) and `unmap_common` calls `xsm_grant_unmapref(XSM_HOOK, ld, rd)` (`1452`). No privileged operation is exposed without an XSM check in this chunk (`CONFIG_XSM` is disabled in `r43/xen/.config`).
- Leads: none.

## l. Chunk XSA history (`XSA-234`, `XSA-543`)
- Checked `xsa-history.tsv` and Qubes patch `0510-xsa543.patch` (`meta/r43/patches.tsv`, `patch-lines.json` lines 41, 42, 50):
  - `XSA-234` added `get_gfn_query` locking and grant-type/MFN verification to `replace_grant_p2m_mapping` (lines 49-64) and PTE permission checks for PV (`16b1414de91b`).
  - `XSA-543` (`0510-xsa543.patch`, CVE-2026-142564) is applied in `r43` at `hvm/grant_table.c:41-42,50`, replacing `!p2m_is_grant(type)` with exact `type != exp_type` where `exp_type = (flags & GNTMAP_readonly) ? p2m_grant_map_ro : p2m_grant_map_rw`.
  - Checked completeness in `r43`: `p2m_grant_map_rw` and `p2m_grant_map_ro` are the only two grant types in `p2m_type_t` (`asm/p2m.h:61-62,99-100`), `create_grant_p2m_mapping` rejects all flag combinations except `GNTMAP_host_map` with optional `GNTMAP_readonly` (line 22), and `replace_grant_p2m_mapping` checks exact `exp_type` and `old_mfn == frame` under `p2m_lock`. No remaining RO/RW mismatch in `replace_grant_p2m_mapping`.
- Leads: none.
