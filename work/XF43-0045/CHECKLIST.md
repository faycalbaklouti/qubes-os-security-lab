# Bug-Class Checklist — Chunk X43-0045 (`xen/arch/x86/mm/p2m.c:1478-2213`)

Chunk reviewed in tree `r43` (`xen/arch/x86/mm/p2m.c:1478-2213`, 12 functions, 736 lines).

## a. Sizes, counts, and indices from a guest
- `p2m.c:1620-1624` (`paging_gva_to_gfn`): checked `struct npfec` bitfield widths (`xen/include/xen/mm.h:183-190`) against `PFEC_write_access` (`1U << 1`) and `PFEC_insn_fetch` (`1U << 4`) (`xen/arch/x86/include/asm/processor.h:37,40`). Assigning masked flags without `!!` to 1-bit `unsigned int` bitfields truncates both fields to `0`. Produced **LEAD X43-0045-01**.
- `p2m.c:1656-1682` (`mmio_order`): checked unsigned arithmetic on `start_fn` and `nr` (`(1UL << PAGE_ORDER_2M) - 1`, `nr >> PAGE_ORDER_2M`); 1G branch is disabled (`if ( 0 && ... )`); returns only `PAGE_ORDER_4K` (0) or `PAGE_ORDER_2M` (9).
- `p2m.c:1686-1754` (`map_mmio_regions`, `unmap_mmio_regions`): checked `i += 1UL << order`, `iter < MAP_MMIO_MAX_ITER` (64), `order = ret - 1`, and `int` return conversion (`i <= 64 * 512 = 32768`, fits in signed `int`); caller `xen/common/domctl.c:428-431` checks wrap on `mfn` and `gfn` and `paddr_bits` on `mfn`; backend `ept_set_entry` (`p2m-ept.c:821`) and `p2m_pt_set_entry` (`p2m-pt.c:597`) reject out-of-width `gfn`.
- `p2m.c:1985-2140` (`xenmem_add_to_physmap_one`): checked `idx` (`unsigned long`) and `gfn` (`gfn_t`) handling for `XENMAPSPACE_shared_info` (`idx == 0`), `XENMAPSPACE_grant_table` (passes `unsigned long idx` to `gnttab_map_frame_begin` in `xen/common/grant_table.c:4308`, which narrows to `unsigned int` when calling `gnttab_get_{shared,status}_frame_mfn`; outside this chunk, only maps valid grant frames), `XENMAPSPACE_gmfn`, and `XENMAPSPACE_gmfn_foreign`.
- `p2m.c:2146-2204` (`relinquish_p2m_mapping`): checked `gfn <= p2m->max_mapped_pfn` and `gfn += 1UL << order`; `max_mapped_pfn` is bounded by page-table width (`< 1UL << 45`), preventing wrap.
- Leads produced: **X43-0045-01**.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- `p2m.c:1517-1519` (`p2m_get_nestedp2m_locked`): indexes `d->arch.nested_p2m[i]` with fixed loop counter `0..MAX_NESTEDP2M-1` (not guest-controlled).
- `p2m.c:2001-2038` (`xenmem_add_to_physmap_one`): `switch ( space )` has no array lookup; `XENMAPSPACE_grant_table` delegates array indexing to `gnttab_get_{shared,status}_frame_mfn` (`xen/common/grant_table.c:4186,4217`), which use `array_index_nospec()`.
- `p2m.c:2067` (`xenmem_add_to_physmap_one`): `get_gpfn_from_mfn(mfn_x(mfn))` uses an `mfn` already obtained from trusted Xen/P2M tables (`shared_info`, grant table, or `get_gfn_unshare` + `get_page_from_mfn`).
- `p2m.c:1759-1857` (`audit_p2m`): not compiled (`P2M_AUDIT == 0`).
- Leads produced: none.

## c. Guest memory double fetch and guest handle copies
- Audited all 12 functions (`p2m.c:1478-2213`): none call `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`; hypercall callers in `xen/common/memory.c`, `xen/common/domctl.c`, and `xen/arch/x86/hvm/dm.c` copy arguments into stack locals before invoking functions in this chunk. `paging_gva_to_gfn` (`p2m.c:1605-1654`) delegates guest page-table reads to `mode->gva_to_gfn` / `hostmode->gva_to_gfn`.
- Leads produced: none.

## d. Locking, lock order, RCU, teardown races, and use-after-free
- `p2m.c:1480-1550` (`p2m_get_nestedp2m_locked`, `p2m_get_nestedp2m`): checked lock order `nestedp2m_lock(d)` (order 8, `mm-locks.h:240`) -> `p2m_lock(p2m)` (order 16, `mm-locks.h:267`) on all paths including LRU flush (`p2m.c:1530-1532`) and unlock on exit (`nestedp2m_unlock(d)` at `p2m.c:1539`, `p2m_unlock(p2m)` in `p2m_get_nestedp2m:1547` or caller `nested_hap.c:228`).
- `p2m.c:1561-1603` (`np2m_schedule`): checked `p2m_lock`/`p2m_unlock` balance (`p2m.c:1579,1601`); also noted that `p2m.c:1580` compares `p2m->np2m_base` (low 12 bits masked at `p2m.c:1490`) against raw `nhvm_vcpu_p2m_base(curr)`, where `nsvm_vcpu_hostcr3` (`svm/nestedsvm.c:847-850`) does not mask low 12 bits (causes spurious ASID flush/invalidation on nested SVM if low bits are set; off under Qubes defaults, non-security).
- `p2m.c:1686-1754` (`map_mmio_regions`, `unmap_mmio_regions`): locking occurs inside `set_typed_p2m_entry` and `clear_mmio_p2m_entry` per iteration; caller `common/domctl.c:444-475` holds `iocaps_double_lock(d, false)`.
- `p2m.c:1876-1983` (`p2m_add_foreign`): checked RCU lock/unlock balance on `fdom` (`p2m.c:1891,1894,1979-1980`) and `get_gfn_unshare`/`put_gfn` balance (`p2m.c:1926,1970`). Checked `is_special_page` branch (`p2m.c:1935-1937`), which shares the same unpinned `p2m_remove_page` pattern as `p2m.c:2080-2082` (documented as variant under X43-0045-02; unreachable past `xsm_map_gmfn_foreign` at `p2m.c:1903` under Qubes defaults).
- `p2m.c:1985-2140` (`xenmem_add_to_physmap_one`): checked `grant_write_lock` (`gnttab_map_frame_begin:4320`) -> `p2m_lock` (`get_gfn_unshare:2059`) lock order against `xen/common/grant_table.c` (consistent: always `grant_lock` before `p2m_lock`). On `XENMAPSPACE_gmfn` and `XENMAPSPACE_shared_info`, `grant_write_lock` is not held; at `p2m.c:2080-2082`, `p2m_remove_page(d, gfn, prev_mfn, PAGE_ORDER_4K)` clears `M2P[prev_mfn]` (`p2m.c:555`) while `p2m->defer_flush > 0` (`mm-locks.h:320`) and (for `XENMAPSPACE_gmfn_range`) while `this_cpu(iommu_dont_flush_iotlb) == 1` (`common/memory.c:897`), without taking a page reference on `prev_mfn`. A concurrent vCPU calling `gnttab_unpopulate_status_frames()` (`grant_table.c:1854-1908`) reads `INVALID_GFN`, skips `p2m_lock`, and frees the Xen heap status page before EPT/NPT and IOMMU TLB flushes. Produced **LEAD X43-0045-02**.
- `p2m.c:2146-2204` (`relinquish_p2m_mapping`): `p2m_lock`/`p2m_unlock` balanced (`p2m.c:2157,2201`); called only when `d->is_dying` and domain is paused.
- Leads produced: **X43-0045-02**.

## e. Reference counts (`get_page`/`put_page`, domain/RCU refs, grant counts)
- `p2m.c:1876-1983` (`p2m_add_foreign`): verified `fdom` RCU refs, `page` ref from `get_page_from_gfn` (`p2m.c:1911` -> `put_page` at `p2m.c:1976`, with `p2m_entry_modify` taking the P2M's own ref at `asm/p2m.h:1054`), and `prev_page` ref on non-special branch (`p2m.c:1941` -> `p2m.c:1973`). Missing `get_page` on `is_special_page` branch (`p2m.c:1935-1937`, variant of X43-0045-02).
- `p2m.c:1985-2140` (`xenmem_add_to_physmap_one`): verified `page` ref (`p2m.c:2030` -> `*extra.ppage` transfer at `p2m.c:2119` or `put_page` at `p2m.c:2134`), `gnttab_map_frame_begin`/`end` ref (`grant_table.c:4340,4354`), and `prev_page` ref (`p2m.c:2086` -> `p2m.c:2137`). Found two gaps: (1) no `get_page` on `is_special_page(mfn_to_page(prev_mfn))` at `p2m.c:2080-2082`; (2) when `rc != 0` after `p2m_remove_page(d, _gfn(old_gfn), mfn, PAGE_ORDER_4K)` (`p2m.c:2099`) during `XENMAPSPACE_gmfn_range` with IOMMU, `p2m.c:2117` skips transferring `page` to `*extra.ppage` and `p2m.c:2134` calls `put_page(page)` before `iommu_iotlb_flush_all()` (`common/memory.c:939`). Produced **LEAD X43-0045-02**.
- Also checked self-grant overwrite at `p2m.c:2083-2094`: `guest_remove_page` drops `PGC_allocated` while leaving the grant maptrack entry holding its reference until `gnttab_release_mappings` (`grant_table.c:3983-3988`), preventing UAF or underflow.
- Leads produced: **X43-0045-02**.

## f. Error paths leaving state half-updated
- `p2m.c:1686-1754` (`map_mmio_regions`, `unmap_mmio_regions`): partial progress returns positive count `i` (`p2m.c:1718,1753`), matching caller retry semantics in `common/domctl.c:456,468`, `vpci/header.c:88-94`, and `iommu.c:368`.
- `p2m.c:1958-1982` (`p2m_add_foreign`): if `set_foreign_p2m_entry` fails after `prev_mfn` removal, slot remains `p2m_invalid` with refs properly released.
- `p2m.c:2098-2139` (`xenmem_add_to_physmap_one`): if `p2m_add_page` fails at `p2m.c:2103` after `p2m_remove_page(old_gfn)` at `p2m.c:2099`, `mfn` is unmapped from `old_gfn` with `M2P[mfn] = INVALID_M2P_ENTRY`; on normal RAM this only orphans the guest's own page until destroy, but on a grant v2 status frame under `XENMAPSPACE_gmfn_range` with IOMMU, `p2m.c:2117-2134` drops `page` before `common/memory.c:939` flushes IOTLB. Included in **LEAD X43-0045-02**.
- `p2m.c:2179-2186` (`relinquish_p2m_mapping`): on `p2m_set_entry` error, breaks out without advancing `gfn`, saves `p2m->teardown_gfn`, unlocks `p2m`, returns error.
- Leads produced: **X43-0045-02**.

## g. Hypercall continuations and preemption
- `p2m.c:1686-1754` (`map_mmio_regions`, `unmap_mmio_regions`): bounded to `MAP_MMIO_MAX_ITER` (64) iterations; inner retry loop strictly decreases `order` (`order = ret - 1` where `cur_order < order`, at most 2 tries).
- `p2m.c:1985-2140` (`xenmem_add_to_physmap_one`): single-page work; callers `xenmem_add_to_physmap` (`common/memory.c:916-922`, max 16 pages with IOMMU) and `xenmem_add_to_physmap_batch` (`common/memory.c:1015-1016`) check `hypercall_preempt_check()`.
- `p2m.c:2146-2204` (`relinquish_p2m_mapping`): checks `!(++count & 0xff) && hypercall_preempt_check()` (`p2m.c:2191`), persists `p2m->teardown_gfn = gfn`, returns `-ERESTART`.
- Leads produced: none.

## h. `ASSERT()`, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Checked every macro across lines 1478-2213:
  - `p2m.c:1567`: `ASSERT(dir == NP2M_SCHEDLE_IN || dir == NP2M_SCHEDLE_OUT)` — constant caller args.
  - `p2m.c:1647`: `ASSERT((l2_gfn & ((1UL << l1_page_order) - 1)) == ...)` — debug-only, nested HVM off.
  - `p2m.c:1697,1712,1732,1747`: `ASSERT_UNREACHABLE()` / `ASSERT(ret <= order)` — guarded by `paging_mode_translate(d)` and `cur_order < order`.
  - `p2m.c:1885,1999`: `ASSERT(!p2m_locked_by_me(...))` — verified at callers.
  - `p2m.c:2068`: `ASSERT(!SHARED_M2P(old_gfn))` — mem_sharing disabled in Qubes and `p2m_is_shared` rejected at `p2m.c:2025`.
  - `p2m.c:2155`: `BUG_ON(!d->is_dying)` — only called from `domain_relinquish_resources` after `domain_kill` sets `d->is_dying`.
  - `p2m.c:2170,2174,2175,2184,2198`: debug-only `ASSERT`s in `relinquish_p2m_mapping`, invariants hold.
- Leads produced: none.

## i. Uninitialized data copied to a guest
- None of the 12 functions in `p2m.c:1478-2213` copy structures or buffers to guest memory.
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- `CONFIG_PV32` is disabled in Qubes `xen/.config`.
- PV vs HVM/PVH: `map_mmio_regions`, `unmap_mmio_regions`, `p2m_add_foreign`, `xenmem_add_to_physmap_one`, and `relinquish_p2m_mapping` all require `paging_mode_translate(d)` (HVM/PVH); PV64 stub domains cannot be `d`/`tdom`, though they can target their HVM domain via `XEN_DOMCTL_memory_mapping`, `XEN_DMOP_relocate_memory`, and `XENMEM_add_to_physmap(_batch)`.
- Multi-vCPU concurrency: checked cross-vCPU races on `p2m_lock`, `M2P`, EPT/NPT TLBs, and `grant_table` locks; found concurrent vCPU race in `xenmem_add_to_physmap_one` (`p2m.c:2080-2082`, `2117-2134`) vs `gnttab_unpopulate_status_frames()` (`grant_table.c:1854-1908`). Produced **LEAD X43-0045-02**.
- Leads produced: **X43-0045-02**.

## k. XSM checks and `scope.tsv` reachability audit
- `map_mmio_regions` / `unmap_mmio_regions`: guarded by `xsm_iomem_mapping(XSM_DM_PRIV, d, mfn, mfn_end, add)` + `iomem_access_permitted` on both `current->domain` and `d` (`common/domctl.c:433,447-448`), reachable from a stub domain targeting its HVM guest.
- `p2m_add_foreign`: guarded by `xsm_map_gmfn_foreign(XSM_TARGET, tdom, fdom)` (`p2m.c:1903`); under Qubes defaults (PV64 dom0, PV64 stub domains, XSM off), no untrusted translated domain satisfies `XSM_TARGET` against another domain, so all untrusted callers fail with `-EPERM` (or earlier `-ESRCH`/`-EINVAL`).
- `xenmem_add_to_physmap_one`: guarded by `xatp_permission_check` (`common/memory.c:1109-1123`) enforcing `xsm_add_to_physmap(XSM_TARGET, current->domain, d)`; reachable by any HVM/PVH guest on itself and by a stub domain on its HVM guest (including via `XEN_DMOP_relocate_memory`, `hvm/dm.c:575`).
- `relinquish_p2m_mapping`: dom0-only (`XEN_DOMCTL_destroydomain`).
- `scope.tsv` reachability note comparison: `scope.tsv` correctly classifies `xen/arch/x86/mm/p2m.c` as `G` and notes that altp2m, PoD, and nested p2m are off unless configured, but omits that a PV64 stub domain also reaches `map_mmio_regions`/`unmap_mmio_regions` via `XEN_DOMCTL_memory_mapping` (`XSM_DM_PRIV`, for permitted MMIO ranges) and reaches `xenmem_add_to_physmap_one` via `XEN_DMOP_relocate_memory` (`XSM_DM_PRIV`) and `XENMEM_add_to_physmap(_batch)`.
- Leads produced: none.

## l. Chunk's own XSA history
- Reviewed `xsa-history.tsv` for `xen/arch/x86/mm/p2m.c` (`XSA-11`..`XSA-540`), focusing on fixes touching lines 1478-2213:
  - `XSA-379` (`f147422bf947`, lock scope in `xenmem_add_to_physmap_one`), `XSA-384` (`eb6bbf7b30da`, status frame refcount in `gnttab_map_frame`), `XSA-486` (`02708d3b51b0`, holding `grant_write_lock` across `XENMAPSPACE_grant_table` in `xenmem_add_to_physmap_one`): verified `XENMAPSPACE_grant_table` holds `grant_write_lock`, but `XENMAPSPACE_gmfn` and `XENMAPSPACE_shared_info` do not.
  - `XSA-535` (`0508-xsa535-2.patch` on `xenmem_add_to_physmap_one`, `0509-xsa535-3.patch` on `p2m_add_foreign`): **fix is incomplete** — both patches pinned `prev_page` across `put_gfn()` only on the `!is_special_page` branch (`p2m.c:2083-2094`, `p2m.c:1938-1949`), leaving `is_special_page(mfn_to_page(prev_mfn))` (`p2m.c:2080-2082`, `p2m.c:1935-1937`) unpinned.
  - `XSA-537` (`0511-xsa537.patch` on `xenmem_add_to_physmap`): **fix is incomplete in interaction with `xenmem_add_to_physmap_one`** — `p2m.c:2080-2082` does not suspend `iommu_dont_flush_iotlb` when removing a special page (unlike `guest_remove_page`), and `p2m.c:2117-2134` drops `page` before `common/memory.c:939` runs `iommu_iotlb_flush_all()` when `rc != 0` after `p2m_remove_page(old_gfn)`.
- Leads produced: **X43-0045-02**.
